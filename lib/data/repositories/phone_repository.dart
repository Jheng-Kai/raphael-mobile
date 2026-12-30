import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data' show BytesBuilder;

import 'package:file_selector/file_selector.dart';
import 'package:mime/mime.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as path;

import '../models/wire.dart';
import '../services/cache.dart';
import '../services/link.dart';

part 'history.dart';
part 'dictation.dart';
part 'computer.dart';
part 'outbox.dart';
part 'members.dart';
part 'models.dart';
part 'preferences.dart';
part 'questions.dart';
part 'rooms.dart';
part 'search.dart';
part 'side_chats.dart';
part 'tasks.dart';
part 'reconcile.dart';

enum LinkState { connecting, connected, offline }

class PhoneRepository extends ChangeNotifier {
  PhoneRepository(this._link, this._cache);
  final Link _link;
  final Cache _cache;
  StreamSubscription<String?>? _connection;
  StreamSubscription<Change>? _events;
  Timer? _delay, _retry;
  int _generation = 0;
  bool _closed = false;
  int cacheRevision = 0;
  Future<void> _pending = Future.value();
  Future<void> _sending = Future.value();
  final _queued = <String>{};
  final _revisions = <int, String>{};
  bool foreground = true;
  Future<void> _saving = Future.value();
  Future<void>? _erasing;
  bool paired = false, pairing = false, loaded = false;
  String? problem;
  String computer = '';
  LinkState state = LinkState.connecting;
  bool get online => state == LinkState.connected;
  Set<int>? _listed;
  List<Member> members = [];
  List<Room> rooms = [];
  final running = <Thread>{};
  final parents = <Thread, Turn>{};
  final _older = <Thread, int?>{};
  ({Thread thread, int id})? _around;
  final _removed = <Thread>{};
  final readThrough = <Thread, int>{};
  final profiles = <int, Json>{};
  final pictures = <int, Uint8List>{};
  final history = <Thread, List<Turn>>{};
  final conversations = <int, List<Json>>{};
  final sides = <String, Json>{};
  ({Thread thread, String id, String request})? openSide;
  final markers = <String, Json>{};
  final drafts = <String, Json>{};
  final queue = <String, Json>{};
  final failed = <String>{};
  final _deciding = <String>{};
  List<Json> waiting = [];
  Json current = {};
  Json options = {};
  Json shared = {};
  Json overview = {};
  final details = <String, Json>{};
  int? openedTask, choosingFor;
  List<String> zones = const [];
  Future<void> _settingsQueue = Future.value();
  Thread? viewing;
  String version = '';
  String timeZone = 'UTC';

  Future<void> start() async {
    final record = await _link.saved();
    if (record == null) {
      await _cache.clear();
      return;
    }
    paired = true;
    final prefs = await _cache.read('settings');
    computer = (prefs['computer'] ?? {}).str('name');
    options = prefs['options'] ?? {};
    shared = prefs['shared'] ?? {};
    final lists = await _cache.read('list');
    final list = lists['members'];
    overview = lists['tasks'] ?? {};
    details.addAll(await _cache.read('tasks'));
    rooms = Room.readList(lists['rooms'] ?? {});
    if (list != null) {
      members = Member.read(list);
      loaded = true;
    }
    for (final e in (await _cache.read('profiles')).entries) {
      profiles[int.parse(e.key)] = e.value;
    }
    sides.addAll(await _cache.read('sides'));
    markers.addAll(await _cache.read('markers'));
    drafts.addAll(await _cache.read('drafts'));
    queue.addAll(await _cache.read('outbox'));
    for (final entry in (await _cache.read('pictures')).entries) {
      final id = int.parse(entry.key);
      _revisions[id] = entry.value.str('rev');
      pictures[id] = base64Decode(entry.value.str('data'));
    }
    changed();
    unawaited(_connect(record: record));
  }

  Future<File> download(Json info) async {
    final generation = _generation;
    final id = info.str('id');
    final library =
        info['member_id'] is int &&
        (id.startsWith('delivered-file:') || id.startsWith('attachment:'));
    final token = library ? _libraryKey(info.number('member_id'), id) : id;
    final file = _file(token, info.str('name'), download: true);
    if (await file.exists()) return file;
    final size =
        info['size'] as int? ??
        (await _read('attachments.info', {'id': id})).number('size');
    final temp = File('${file.path}.${_id()}');
    await file.parent.create(recursive: true);
    try {
      final output = await temp.open(mode: FileMode.write);
      try {
        var offset = 0;
        while (offset < size) {
          final result = await _read(
            library ? 'members.library_file' : 'attachments.get',
            {
              if (library) 'member_id': info['member_id'],
              'id': id,
              'offset': offset,
              'length': min(_chunk, size - offset),
            },
          );
          final bytes = base64Decode(result.str('data'));
          if (result['offset'] != offset ||
              bytes.isEmpty ||
              offset + bytes.length > size) {
            throw const LinkError('truncated');
          }
          await output.writeFrom(bytes);
          offset += bytes.length;
        }
      } finally {
        await output.close();
      }
      if (generation != _generation) throw const LinkError('offline');
      return await temp.rename(file.path);
    } catch (_) {
      if (await temp.exists()) await temp.delete();
      rethrow;
    }
  }

  Future<void> configure(String key, Object? value) async {
    options = {...options, key: value};
    changed();
    await _cache.put('settings', 'options', options);
  }

  Future<void> pair(String code) async {
    if (_erasing != null) await _erasing;
    if (pairing || paired) return;
    pairing = true;
    problem = null;
    changed();
    await _connect(code: code.trim());
  }

  void _connecting() {
    _delay?.cancel();
    state = LinkState.connecting;
    _delay = Timer(const Duration(seconds: 5), () {
      state = LinkState.offline;
      changed();
    });
    changed();
  }

  Future<void> _connect({String? code, String? record}) async {
    final generation = ++_generation;
    _retry?.cancel();
    _connecting();
    try {
      await _disconnect();
      if (generation != _generation) return;
      await _link.open(code: code, record: record);
      if (generation != _generation) return;
      _events = _link.events.listen((change) {
        if (generation != _generation) return;
        final key = jsonEncode([
          change.method,
          SplayTreeMap<String, Object?>.from(change.params),
        ]);
        if (_queued.add(key)) _schedule(() => _change(change), event: key);
      });
      _connection = _link.connections().listen(
        (saved) {
          if (generation != _generation) return;
          if (saved == null) {
            _connecting();
            return;
          }
          _delay?.cancel();
          state = LinkState.connected;
          problem = null;
          _schedule(() async {
            if (!paired) {
              _saving = _link.save(saved);
              await _saving;
            }
            if (generation != _generation) return;
            paired = true;
            pairing = false;
            changed();
            try {
              await _sync();
            } finally {
              _sendQueued();
            }
          });
        },
        onError: (Object e) {
          if (generation == _generation) unawaited(_error(e));
        },
      );
    } catch (e) {
      if (generation == _generation) await _error(e);
    }
  }

  Future<void> _disconnect() async {
    final subscription = _connection;
    _connection = null;
    final events = _events;
    _events = null;
    _queued.clear();
    await _link.close();
    await subscription?.cancel();
    await events?.cancel();
  }

  Future<void> _error(Object error) async {
    final code = error is LinkError ? error.code : 'offline';
    if (!paired || code == 'unauthorized') {
      await unpair(paired ? null : code);
      return;
    }
    problem = code;
    _connecting();
    _retry = Timer(const Duration(seconds: 5), () async {
      final generation = _generation;
      final record = await _link.saved();
      if (generation == _generation && paired && record != null) {
        await _connect(record: record);
      }
    });
  }

  void _report(Object error, StackTrace stack) => FlutterError.reportError(
    FlutterErrorDetails(exception: error, stack: stack),
  );

  void _schedule(
    Future<void> Function() work, {
    String? event,
    bool local = false,
  }) {
    _pending = _enqueue(_pending, work, event: event, local: local);
  }

  void _sendQueued() {
    if (queue.isNotEmpty) _sending = _enqueue(_sending, _flush);
  }

  Future<void> _enqueue(
    Future<void> previous,
    Future<void> Function() work, {
    String? event,
    bool local = false,
  }) async {
    final generation = _generation;
    await previous;
    if (generation != _generation) return;
    if (event != null) _queued.remove(event);
    if (!local && !online) return;
    try {
      await work();
    } catch (error, stack) {
      if (generation != _generation) return;
      if (error is! LinkError || !error.transient) {
        _report(error, stack);
      } else if (online) {
        _retry?.cancel();
        _retry = Timer(const Duration(seconds: 2), () {
          _sendQueued();
          _schedule(_sync);
        });
      }
    }
  }

  Future<Json> _read(String method, [Json params = const {}]) async {
    final generation = _generation;
    if (!online) throw const LinkError('offline');
    final value = await _link.request(method, params);
    if (generation != _generation) throw const LinkError('offline');
    return value;
  }

  Future<void> unpair([String? reason]) => _erasing ??= _erase(reason);

  Future<void> _erase(String? reason) async {
    ++_generation;
    paired = false;
    _retry?.cancel();
    _delay?.cancel();
    state = LinkState.offline;
    _listed = null;
    members = [];
    history.clear();
    rooms = [];
    running.clear();
    parents.clear();
    _removed.clear();
    _older.clear();
    _around = null;
    readThrough.clear();
    conversations.clear();
    pictures.clear();
    profiles.clear();
    _revisions.clear();
    sides.clear();
    openSide = null;
    markers.clear();
    drafts.clear();
    queue.clear();
    failed.clear();
    _deciding.clear();
    waiting = [];
    current = {};
    options = {};
    shared = {};
    details.clear();
    openedTask = null;
    choosingFor = null;
    overview = {};
    viewing = null;
    computer = '';
    pairing = loaded = false;
    problem = reason;
    try {
      await Future.wait([
        _disconnect(),
        _saving.whenComplete(() => _link.save(null)),
        _cache.clear(),
      ]);
    } finally {
      _erasing = null;
      changed();
    }
  }

  void changed() {
    if (!_closed) notifyListeners();
  }

  @override
  void dispose() {
    _closed = true;
    ++_generation;
    _delay?.cancel();
    _retry?.cancel();
    unawaited(_disconnect());
    unawaited(_cache.close());
    super.dispose();
  }
}
