import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raphael_mobile/data/models/wire.dart';
import 'package:raphael_mobile/data/services/cache.dart';
import 'package:raphael_mobile/data/services/link.dart';

Json fixture(String method) =>
    decodeObject(File('rust/link/contract/$method.json').readAsStringSync());
List<Json> samples(String name) => (jsonDecode(
  File('rust/link/contract/$name.json').readAsStringSync(),
) as List<Object?>).cast<Json>();

class MemoryCache extends Cache {
  MemoryCache([Directory? root])
    : super(
        NativeDatabase.memory(),
        directory: root ?? Directory('unused'),
        downloads: Directory('${root?.path ?? 'unused'}/downloads'),
      );
}

List<Object> reported() {
  final errors = <Object>[];
  final previous = FlutterError.onError;
  FlutterError.onError = (details) => errors.add(details.exception);
  addTearDown(() => FlutterError.onError = previous);
  return errors;
}

Future<void> until(bool Function() done) => Future.doWhile(() async {
  await Future<void>.delayed(const Duration(milliseconds: 5));
  return !done();
}).timeout(const Duration(seconds: 5));

class FakeLink implements Link {
  String? record;
  final status = StreamController<String?>.broadcast();
  final changes = StreamController<Change>.broadcast();
  final calls = <(String, Json)>[];
  bool lose = false;
  int closes = 0;
  Future<Json?> Function(String, Json)? intercept;
  Object? openError;
  @override
  Future<void> open({String? code, String? record}) async {
    if (openError != null) throw openError!;
  }

  @override
  Future<void> close() async {
    closes++;
  }

  final frames = <LiveFrame>[];
  @override
  Future<void> protectPicture(bool value) async {}
  @override
  Future<LiveFrame?> nextPicture() async => frames.removeAt(0);
  @override
  Future<void> stopPictures() async {}
  @override
  Future<String?> saved() async => record;
  @override
  Future<void> save(String? value) async {
    record = value;
  }

  @override
  Stream<String?> connections() => status.stream;
  @override
  Stream<Change> get events => changes.stream;
  void connect() => status.add('[[],{"id":"example"}]');
  @override
  Future<Json> request(String method, [Json params = const {}]) async {
    calls.add((method, params));
    final value = await intercept?.call(method, params);
    if (value != null) return value;
    if (method == 'agent_ask_text' && lose) {
      lose = false;
      status.add(null);
      throw const LinkError('offline');
    }
    if (method == 'cache.removed') return {};
    final data = fixture(method);
    if (method == 'attachments.upload' && params['action'] != 'begin') {
      return data
          .rows('examples')
          .firstWhere((e) => e.object('params')['action'] == params['action'])
          .object('result');
    }
    if (method == 'attachments.get') {
      final full = data.rows('examples').first.object('result');
      return {...full, 'offset': 0, 'size': 6};
    }
    if (method == 'agent.history.list' && params.containsKey('turn_ids')) {
      return data.rows('examples').first.object('result');
    }
    return data.object('result');
  }
}
