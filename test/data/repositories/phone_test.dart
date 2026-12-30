import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raphael_mobile/data/models/wire.dart';
import 'package:raphael_mobile/data/repositories/phone_repository.dart';

import '../../fake_link.dart';

class TracedCache extends MemoryCache {
  TracedCache(Directory super.root);
  final reads = <String>[];
  Future<void> Function(String)? beforeTurnDelete;
  @override
  Future<void> remove(String section, String key) async {
    if (section == 'turns') await beforeTurnDelete?.call(key);
    await super.remove(section, key);
  }

  Completer<void>? clearing;
  @override
  Future<void> clear() async {
    await clearing?.future;
    await super.clear();
  }

  @override
  Future<Map<String, Json>> read(String section) {
    reads.add(section);
    return super.read(section);
  }
}

void main() {
  const thread = (member: 7, conversation: 42);
  late Directory root;
  late FakeLink link;
  late TracedCache cache;
  late PhoneRepository repo;
  setUp(() {
    link = FakeLink();
    root = Directory.systemTemp.createTempSync();
    cache = TracedCache(root);
    repo = PhoneRepository(link, cache);
  });
  tearDown(() async {
    repo.dispose();
    await link.status.close();
    await link.changes.close();
    root.deleteSync(recursive: true);
  });
  Future<void> pair() async {
    await repo.pair('{}');
    expect(repo.paired, isFalse);
    link.connect();
    await until(() => repo.waiting.isNotEmpty);
    repo.enter(thread);
    await until(() => link.calls.last.$1 == 'conversations.list');
  }

  test('pairing waits for the computer and removal erases all state', () async {
    await pair();
    expect(link.record, isNotNull);
    await repo.draft(thread, {'text': 'note'});
    link.status.add(null);
    await until(() => !repo.online);
    await repo.send(thread, {'text': 'unsent'});
    final removed = Completer<void>();
    void observe() {
      if (!repo.paired && !removed.isCompleted) removed.complete();
    }

    repo.addListener(observe);
    link.status.addError(const LinkError('unauthorized'));
    await removed.future.timeout(const Duration(seconds: 5));
    repo.removeListener(observe);
    expect(link.record, isNull);
    expect(repo.problem, isNull);
    expect(repo.history, isEmpty);
    for (final section in ['turns', 'list', 'pictures', 'outbox', 'drafts']) {
      expect(await cache.read(section), isEmpty);
    }
  });

  test(
    'removal hides private state before cleanup and blocks a new pair',
    () async {
      await pair();
      await repo.draft(thread, {'text': 'private'});
      final wait = cache.clearing = Completer<void>();
      final removal = repo.unpair();
      try {
        expect(repo.paired, isFalse);
        expect(repo.history, isEmpty);
        expect(repo.drafts, isEmpty);
        expect(repo.waiting, isEmpty);
        expect(repo.members, isEmpty);
        final next = repo.pair('{}');
        await Future<void>.delayed(Duration.zero);
        expect(repo.pairing, isFalse);
        wait.complete();
        await next;
        expect(repo.pairing, isTrue);
        expect(await cache.read('drafts'), isEmpty);
      } finally {
        if (!wait.isCompleted) wait.complete();
        await removal;
      }
    },
  );

  test('a rejected pairing code can be scanned again', () async {
    link.openError = const LinkError('unauthorized');
    await repo.pair('{}');
    expect(repo.pairing, isFalse);
    expect(repo.problem, 'unauthorized');
    link.openError = null;
    await pair();
    expect(repo.problem, isNull);
  });

  test('a lost receipt retries the same durable request once', () async {
    await pair();
    link.status.add(null);
    await until(() => !repo.online);
    await repo.send(thread, {'text': 'hello'});
    final id = (await cache.read('outbox')).keys.single;
    expect(repo.queue.keys.single, id);
    link.lose = true;
    link.connect();
    await until(() => !link.lose && !repo.online);
    link.connect();
    await until(() => repo.queue.isEmpty);
    expect(
      link.calls
          .where((c) => c.$1 == 'agent_ask_text')
          .map((c) => c.$2['request_id']),
      [id, id],
    );
    expect(await cache.read('outbox'), isEmpty);
  });

  test('one turn refreshes alone and resync rereads the lists', () async {
    await pair();
    link.calls.clear();
    link.changes.add(Change(samples('events').first));
    await until(() => repo.history[thread]!.last.data['status'] == 'confirm');
    expect(link.calls.first.$2['turn_ids'], [91]);
    expect(link.calls.first.$2['after_id'], 91);
    link.changes.add(
      samples('events')
          .map(Change.new)
          .singleWhere((e) => e.method == 'resync'),
    );
    await until(() => link.calls.any((c) => c.$1 == 'conversations.list'));
    expect(
      link.calls.map((c) => c.$1),
      containsAll([
        'members.list',
        'background.waiting.list',
        'agent_question_open',
      ]),
    );
    await until(
      () =>
          link.calls.where((call) => call.$1 == 'agent.history.list').length ==
              2 &&
          link.calls.last.$1 == 'members.read',
    );
  });

  test(
    'background arrivals stay unread until the conversation is visible',
    () async {
      await pair();
      repo.visibility(false);
      link.calls.clear();
      link.changes.add(Change(samples('events').first));
      link.changes.add(Change({'method': 'agent.question'}));
      await until(
        () =>
            link.calls.isNotEmpty &&
            link.calls.last.$1 == 'agent_question_open',
      );
      expect(link.calls.any((call) => call.$1 == 'members.read'), isFalse);
      repo.visibility(true);
      await until(() => link.calls.last.$1 == 'members.read');
    },
  );

  test(
    'only the newest cached page loads and search can reach older turns',
    () async {
      link.record = '[]';
      for (var id = 1; id <= 51; id++) {
        await cache.put('turns', '7/42/$id', {
          ...thread.params,
          'id': id,
          'question': id == 1 ? 'Earlier' : 'Recent',
        });
      }
      await repo.start();
      repo.enter(thread);
      await until(() => repo.history[thread] != null);
      expect(repo.history[thread]!.first.id, 2);
      expect((await repo.search('earlier')).single.id, 1);
      repo.older(thread);
      await until(() => repo.history[thread]!.first.id == 1);
    },
  );

  test(
    'reconnect reconciles deleted conversations, members and cold pages',
    () async {
      link.record = '[]';
      final file = {'id': 'old.bin', 'name': 'old.bin', 'size': 6};
      for (final key in ['7/42', '7/44', '9/45']) {
        final parts = key.split('/').map(int.parse);
        await cache.put('drafts', key, {'text': 'draft'});
        await cache.put('turns', '$key/1', {
          'id': 1,
          'member_id': parts.first,
          'conversation_id': parts.last,
          'text': 'gone',
          'attachments': [file],
        });
      }
      final deleting = Completer<void>(), release = Completer<void>();
      cache.beforeTurnDelete = (key) async {
        if (key == '7/42/1') {
          deleting.complete();
          await release.future;
        }
      };
      final dir = Directory('${cache.downloads.path}/old.bin')
        ..createSync(recursive: true);
      File('${dir.path}/old.bin').writeAsStringSync('data');
      await repo.start();
      link.intercept = (method, p) async => method == 'cache.removed'
          ? {
              'conversation_ids': [44],
              'member_ids': [9],
              'turn_ids': [1],
            }
          : null;
      await until(() => link.status.hasListener);
      link.connect();
      await until(() => repo.waiting.isNotEmpty);
      await deleting.future.timeout(const Duration(seconds: 5));
      final during = repo.search('gone');
      await Future<void>.delayed(Duration.zero);
      release.complete();
      expect(await during, isEmpty);
      expect(repo.drafts.keys, ['7/42']);
      expect((await cache.read('drafts')).keys, ['7/42']);
      expect(await repo.search('gone'), isEmpty);
      expect(repo.history, isEmpty);
      expect(dir.existsSync(), isFalse);
    },
  );

  test(
    'an authoritative older page removes missing turns in its range',
    () async {
      link.intercept = (method, p) async => method == 'agent.history.list'
          ? {
              ...fixture(method).object('result'),
              'oldest': false,
              'next_before_id': 90,
            }
          : null;
      await pair();
      await cache.put('turns', '7/42/80', {
        ...thread.params,
        'id': 80,
        'text': 'erased',
      });
      link.intercept = (method, p) async => method == 'agent.history.list'
          ? {
              'turns': [
                {...thread.params, 'id': 79},
              ],
            }
          : null;
      repo.older(thread);
      await until(() => repo.history[thread]!.first.id == 79);
      expect(repo.history[thread]!.any((t) => t.id == 80), isFalse);
      expect(await repo.search('erased'), isEmpty);
    },
  );

  test(
    'reconnect checks parent messages and cold IDs in bounded batches',
    () async {
      link.record = '[]';
      for (var id = 1; id <= 51; id++) {
        await cache.put('turns', '7/42/$id', {
          ...thread.params,
          'id': id,
          'text': 'old',
        });
      }
      await cache.put('parents', '-5/12', {
        'id': 72,
        'room_id': 5,
        'thread_id': 8,
        'text': 'parent',
      });
      await cache.put('turns', '-5/12/73', {
        'id': 73,
        'room_id': 5,
        'thread_id': 12,
        'text': 'child',
      });
      await cache.put('drafts', '-5/12', {'text': 'reply'});
      link.intercept = (method, p) async {
        if (method != 'cache.removed') return null;
        return {
          'message_ids': [72],
          'turn_ids': p.list('turn_ids'),
        };
      };
      await repo.start();
      await until(() => link.status.hasListener);
      link.connect();
      link.changes.add(Change({'method': 'agent.question'}));
      await until(
        () => link.calls.where((c) => c.$1 == 'cache.removed').length == 2,
      );
      link.changes.add(Change({'method': 'agent.question'}));
      await until(() => link.calls.last.$1 == 'agent_question_open');
      final checks = link.calls.where((c) => c.$1 == 'cache.removed');
      expect(checks.map((c) => c.$2.list('turn_ids').length), [50, 1]);
      expect(checks.first.$2['message_ids'], contains(72));
      expect(await cache.read('parents'), isEmpty);
      expect(await cache.read('turns'), isEmpty);
      expect(repo.drafts, isEmpty);
    },
  );

  test('different events share only identical queued refreshes', () async {
    await pair();
    final started = Completer<void>(), release = Completer<void>();
    link.intercept = (method, p) async {
      if (method == 'members.list' && !started.isCompleted) {
        started.complete();
        await release.future;
      }
      return null;
    };
    link.calls.clear();
    link.changes.add(Change({'method': 'members.changed'}));
    await started.future;
    for (final id in [7, 7, 8, 8]) {
      link.changes.add(
        Change({
          'method': 'conversations.changed',
          'params': {'member_id': id},
        }),
      );
    }
    link.changes.add(Change({'method': 'agent.question'}));
    await Future<void>.delayed(Duration.zero);
    release.complete();
    await until(() => link.calls.last.$1 == 'agent_question_open');
    expect(
      link.calls
          .where((c) => c.$1 == 'conversations.list')
          .map((c) => c.$2['member_id']),
      [7, 8],
    );
  });

  test('reactions target one message and reload the affected turn', () async {
    await pair();
    final reaction = fixture('agent.react');
    link.calls.clear();
    await repo.react(
      repo.history[thread]!.last,
      'reply',
      reaction.object('params').str('emoji'),
    );
    await until(() => link.calls.length >= 2);
    expect(link.calls.first.$2, reaction['params']);
    expect(link.calls[1].$2['turn_ids'], [91]);
  });

  test('room questions never appear in a private conversation', () {
    final room = fixture('background.waiting.list').rows('examples').first;
    repo.waiting = room.object('result').rows('waiting');
    expect(repo.waiting.single['room_id'], isNotNull);
    expect(repo.extra(thread), isEmpty);
  });

  test('cached turns and separate drafts precede a connection', () async {
    link.record = '[]';
    await cache.put(
      'turns',
      '7/42/91',
      fixture('agent.history.list').object('result').rows('turns').first,
    );
    await cache.put('drafts', '7/42', {'text': 'draft'});
    await cache.put('drafts', '7/43', {'text': 'other'});
    await repo.start();
    expect(repo.online, isFalse);
    expect(cache.reads, isNot(contains('turns')));
    expect(repo.history, isEmpty);
    repo.enter(thread);
    await until(() => repo.history[thread]?.isNotEmpty == true);
    expect(repo.history[thread]!.single.question, 'Plan a day trip');
    expect(repo.drafts[thread.key]!['text'], 'draft');
  });

  test(
    'unknown decisions stay closed and a digest is used only once',
    () async {
      await pair();
      final card = repo.current.object('permission');
      expect(
        await repo.answer({...card, 'open_computer': true}, true),
        isFalse,
      );
      expect(await repo.answer({...card, 'digest': ''}, true), isFalse);
      expect(await repo.answer({...card, 'kind': 'unknown'}, true), isFalse);
      final oldStamp = {...card, 'expires_at_ms': 1};
      expect(
        await Future.wait([
          repo.answer(oldStamp, true),
          repo.answer(oldStamp, true),
        ]),
        [true, false],
      );
      expect(
        link.calls.where((c) => c.$1 == 'agent_question_answer').single.$2,
        fixture('agent_question_answer').rows('examples').first['params'],
      );
      await until(() => link.calls.last.$1 == 'background.waiting.list');
    },
  );

  test('file chunks round trip without exposing local paths', () async {
    await pair();
    final file = await repo.stage(
      XFile.fromData(Uint8List.fromList([0, 1, 2, 3, 4, 5]), path: 'note.bin'),
    );
    await repo.send(thread, {
      'text': 'note',
      'attachments': [file],
    });
    await until(() => repo.queue.isEmpty);
    final sent = link.calls.firstWhere((c) => c.$1 == 'agent_ask_text').$2;
    expect(sent.rows('attachments').single.containsKey('local'), false);
    expect(
      link.calls
          .where((c) => c.$1 == 'attachments.upload')
          .map((c) => c.$2['action']),
      ['begin', 'append', 'finish'],
    );
    final info = {'id': 'example.bin', 'name': 'note.bin', 'size': 6};
    final result = await repo.download(info);
    expect(result.readAsBytesSync(), [0, 1, 2, 3, 4, 5]);
    await expectLater(
      repo.download({...info, 'name': '../other'}),
      throwsA(isA<LinkError>()),
    );
    await repo.unpair();
    expect(result.existsSync(), false);
  });

  test('one part of the catch-up that fails holds back no other', () async {
    final errors = reported();
    link.intercept = (method, p) async =>
        method == 'rooms.list' ? throw const LinkError('invalid') : null;
    await pair();
    expect(repo.current, isNotEmpty);
    expect((errors.single as LinkError).code, 'invalid');
  });

  test(
    'an unexpected failure is reported and does not poison later events',
    () async {
      await pair();
      final errors = reported();
      link.calls.clear();
      link.intercept = (method, params) async => method == 'members.list'
          ? {
              'members': [
                {'id': 'bad'},
              ],
            }
          : null;
      link.changes.add(Change({'method': 'members.changed'}));
      link.changes.add(Change({'method': 'agent.question'}));
      await until(() => link.calls.length >= 2);
      expect(errors.single, isA<TypeError>());
      expect(link.calls.last.$1, 'agent_question_open');
    },
  );

  test('while an upload waits a question and turn can arrive', () async {
    await pair();
    final started = Completer<void>(), release = Completer<void>();
    link.calls.clear();
    link.intercept = (method, p) async {
      if (method == 'attachments.upload' && p['action'] == 'append') {
        started.complete();
        await release.future;
      }
      return null;
    };
    final file = await repo.stage(
      XFile.fromData(Uint8List.fromList([0, 1, 2, 3, 4, 5]), path: 'note.bin'),
    );
    await repo.send(thread, {
      'text': 'hi',
      'attachments': [file],
    });
    await started.future;
    link.changes.add(Change({'method': 'agent.question'}));
    link.changes.add(Change(samples('events').first));
    await Future<void>.delayed(const Duration(milliseconds: 100));
    final methods = link.calls.map((c) => c.$1).toList();
    release.complete();
    await until(() => repo.queue.isEmpty);
    expect(methods, containsAll(['agent_question_open', 'agent.history.list']));
  });

  test(
    'a later history commit preserves other turns received during its request',
    () async {
      await pair();
      final started = Completer<void>(), release = Completer<void>();
      link.intercept = (method, p) async {
        if (method == 'agent.history.list') {
          started.complete();
          await release.future;
        }
        return null;
      };
      link.changes.add(Change(samples('events').first));
      await started.future;
      repo.history[thread] = [
        ...repo.history[thread]!,
        Turn({...thread.params, 'id': 95}),
      ];
      release.complete();
      await until(
        () => repo.history[thread]!.any((t) => t.data['status'] == 'confirm'),
      );
      expect(repo.history[thread]!.last.id, 95);
    },
  );

  test('coalesce queued refreshes and mark the visible turn read', () async {
    await pair();
    link.calls.clear();
    final first = Completer<void>(), release = Completer<void>();
    link.intercept = (method, p) async {
      if (method == 'agent.history.list' && !first.isCompleted) {
        first.complete();
        await release.future;
      }
      return null;
    };
    final event = Change(samples('events').first);
    link.changes.add(event);
    await first.future;
    for (var i = 0; i < 10; i++) {
      link.changes.add(event);
    }
    link.changes.add(Change({'method': 'agent.question'}));
    await Future<void>.delayed(Duration.zero);
    release.complete();
    await until(() => link.calls.last.$1 == 'agent_question_open');
    expect(
      link.calls.where((call) => call.$1 == 'agent.history.list'),
      hasLength(2),
    );
    expect(link.calls.where((call) => call.$1 == 'members.read'), isNotEmpty);
  });

  test(
    'a paired phone tries again after any error and closes the old session',
    () async {
      await pair();
      final closes = link.closes;
      link.status.addError(const LinkError('computer_older'));
      await until(() => !repo.online);
      expect(repo.problem, 'computer_older');
      await Future<void>.delayed(const Duration(milliseconds: 5250));
      link.connect();
      await until(() => repo.online);
      expect(repo.problem, isNull);
      expect(link.closes, greaterThan(closes));
      link.calls.clear();
      link.changes.add(Change({'method': 'agent.question'}));
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(
        link.calls.where((c) => c.$1 == 'agent_question_open'),
        hasLength(1),
      );
    },
  );

  test('activity refreshes keep picture revisions in memory', () async {
    await pair();
    cache.reads.clear();
    link.calls.clear();
    link.changes.add(Change({'method': 'members.changed'}));
    link.changes.add(Change({'method': 'agent.question'}));
    await until(
      () =>
          link.calls.isNotEmpty && link.calls.last.$1 == 'agent_question_open',
    );
    expect(cache.reads, isNot(contains('pictures')));
    expect(link.calls.where((c) => c.$1 == 'members.picture'), isEmpty);
  });

  test(
    'retry forgets stale upload tokens while keeping the request id',
    () async {
      await pair();
      final file = await repo.stage(
        XFile.fromData(
          Uint8List.fromList([0, 1, 2, 3, 4, 5]),
          path: 'note.bin',
        ),
      );
      link.intercept = (method, p) async {
        if (method == 'agent_ask_text') throw const LinkError('invalid');
        return null;
      };
      await repo.send(thread, {
        'text': 'ok',
        'attachments': [file],
      });
      await until(() => repo.failed.isNotEmpty);
      final id = repo.queue.keys.single;
      link.intercept = null;
      link.calls.clear();
      await repo.retry(id);
      await until(() => repo.queue.isEmpty);
      await until(
        () =>
            !File('${root.path}/files/${file['local']}/note.bin').existsSync(),
      );
      expect(link.calls.first.$1, 'attachments.upload');
      expect(
        link.calls.firstWhere((c) => c.$1 == 'agent_ask_text').$2['request_id'],
        id,
      );
    },
  );

  test('empty and oversized attachments are different errors', () async {
    await expectLater(
      repo.stage(XFile.fromData(Uint8List(0), path: 'empty.txt')),
      throwsA(isA<LinkError>().having((e) => e.code, 'code', 'empty')),
    );
    await expectLater(
      repo.stage(
        XFile.fromData(
          Uint8List(1),
          path: 'large.bin',
          length: 250 * 1024 * 1024 + 1,
        ),
      ),
      throwsA(isA<LinkError>().having((e) => e.code, 'code', 'oversized')),
    );
  });

  test('a removed conversation takes its unsent message and file', () async {
    await pair();
    final file = await repo.stage(
      XFile.fromData(Uint8List.fromList([1]), path: 'note.bin'),
    );
    link.intercept = (method, p) async => switch (method) {
      'attachments.upload' => throw const LinkError('invalid'),
      'conversations.list' => {'conversations': <Json>[]},
      _ => null,
    };
    final content = {
      'text': 'Ferry',
      'attachments': [file],
    };
    await repo.send(thread, content);
    await until(() => repo.failed.isNotEmpty);
    link.changes.add(
      Change({
        'method': 'conversations.changed',
        'params': {'member_id': 7},
      }),
    );
    await until(() => repo.queue.isEmpty);
    expect(repo.failed, isEmpty);
    await until(
      () => !File('${root.path}/files/${file['local']}/note.bin').existsSync(),
    );
    expect(await cache.read('outbox'), isEmpty);
    await expectLater(repo.send(thread, content), throwsA(isA<LinkError>()));
  });

  test(
    'downloaded files are disposable separately from staged files',
    () async {
      await pair();
      final file = await repo.stage(
        XFile.fromData(
          Uint8List.fromList([0, 1, 2, 3, 4, 5]),
          path: 'note.bin',
        ),
      );
      final downloaded = await repo.download({
        'id': 'download.bin',
        'name': 'note.bin',
        'size': 6,
      });
      expect(
        downloaded.parent.parent.path,
        isNot(Directory('${root.path}/files').absolute.path),
      );
      expect(downloaded.path, contains('downloads'));
      await repo.discard(file);
      await repo.unpair();
      expect(downloaded.existsSync(), isFalse);
    },
  );
}
