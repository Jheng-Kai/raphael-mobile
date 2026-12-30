import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

import '../models/wire.dart';
import '../../src/rust/api.dart';
import '../../src/rust/frb_generated.dart';
import 'cache.dart';
import 'link.dart';

class PhoneLink implements Link {
  static const _platform = MethodChannel('raphael/phone');
  static const _keys = FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.unlocked_this_device,
    ),
    aOptions: AndroidOptions(resetOnError: false),
  );
  static const _name = 'pair';
  final _events = StreamController<Change>.broadcast();
  Session? _session;
  AppLifecycleListener? _life;
  int _generation = 0;

  @override
  Future<void> protectPicture(bool enabled) =>
      _platform.invokeMethod<void>('protectPicture', enabled);
  static Future<List<String>> zones() async =>
      await _platform.invokeListMethod<String>('zones') ?? [];
  static Future<String> timeZone() async =>
      await _platform.invokeMethod<String>('timeZone') ?? 'UTC';

  static Future<Cache> initialize() async {
    await RustLib.init();
    final directory = await _platform.invokeMethod<String>('directory');
    final cache = await getApplicationCacheDirectory();
    return Cache(
      NativeDatabase.createInBackground(await database(directory!)),
      directory: Directory(directory),
      downloads: Directory(path.join(cache.path, 'downloads')),
    );
  }

  static Future<File> database(String directory) async {
    final file = File(path.join(directory, 'conversations.sqlite'));
    if (!await file.exists()) await _keys.delete(key: _name);
    return file;
  }

  @override
  Future<String?> saved() => _keys.read(key: _name);
  @override
  Future<void> save(String? record) => record == null
      ? _keys.delete(key: _name)
      : _keys.write(key: _name, value: record);

  @override
  Future<void> open({String? code, String? record}) async {
    if (_session != null) await close();
    final generation = ++_generation;
    try {
      final session = await Session.open(
        code: code,
        saved: record,
        name: Platform.isIOS ? 'iPhone' : 'Android',
      );
      if (generation != _generation) {
        await session.stop();
        session.dispose();
        return;
      }
      _session = session;
      _platform.setMethodCallHandler((call) async {
        if (call.method == 'network') await session.networkChange();
      });
      _life = AppLifecycleListener(
        onPause: () => unawaited(session.foreground(active: false)),
        onResume: () => unawaited(session.foreground(active: true)),
      );
    } on String catch (e) {
      throw LinkError(e);
    }
  }

  @override
  Stream<Change> get events => _events.stream;

  @override
  Stream<String?> connections() async* {
    final s = _session!;
    try {
      while (s == _session) {
        final saved = await s.online();
        if (s != _session) return;
        yield saved;
        while (s == _session) {
          final next = await s.nextEvent();
          if (next == null) break;
          if (s == _session) _events.add(Change(decodeObject(next)));
        }
        yield null;
      }
    } on String catch (e) {
      if (s == _session) throw LinkError(e);
    }
  }

  @override
  Future<Json> request(String method, [Json params = const {}]) async {
    final session = _session;
    if (session == null) throw const LinkError('offline');
    try {
      return decodeObject(
        await session.request(method: method, params: jsonEncode(params)),
      );
    } on String catch (e) {
      throw LinkError(e);
    }
  }

  @override
  Future<LiveFrame?> nextPicture() async {
    final session = _session;
    if (session == null) return null;
    final value = await session.nextPicture();
    if (value == null || session != _session) return null;
    return (header: decodeObject(value.header), bytes: value.bytes);
  }

  @override
  Future<void> stopPictures() async {
    await _session?.stopPictures();
  }

  @override
  Future<void> close() async {
    ++_generation;
    _life?.dispose();
    _life = null;
    _platform.setMethodCallHandler(null);
    final s = _session;
    _session = null;
    await s?.stop();
    s?.dispose();
  }
}
