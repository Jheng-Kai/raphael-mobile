import 'package:flutter_test/flutter_test.dart';
import 'package:raphael_mobile/data/models/wire.dart';
import 'package:raphael_mobile/data/repositories/phone_repository.dart';
import 'package:raphael_mobile/ui/side/side_model.dart';

import '../fake_link.dart';

void main() {
  test(
    'a quoted side chat resumes offline sends and follows side changes',
    () async {
      final link = FakeLink(), cache = MemoryCache();
      final repo = PhoneRepository(link, cache)..options['haptics'] = false;
      addTearDown(repo.dispose);
      await repo.pair('{}');
      link.connect();
      await until(() => repo.jobs.isNotEmpty);
      final request = fixture('agent.history.side.ask');
      final p = request.object('params');
      final m = SideModel(repo, p.thread, {}, p.object('quote'));
      addTearDown(m.dispose);
      link.status.add(null);
      await until(() => !repo.online);
      m.input.text = 'x' * (SideChats.maxQuestion + 1);
      await m.send();
      expect(repo.queue, isEmpty);
      expect(m.tooLong, isTrue);
      m.input.text = p.str('question');
      await m.send();
      final pending = repo.queue.values.single;
      expect(pending, {...p, 'request_id': m.request});
      expect((await cache.read('outbox')).values.single, pending);
      link.connect();
      await until(() => m.messages.isNotEmpty);
      expect(m.id, request.object('result')['chat_id']);
      expect(repo.queue, isEmpty);
      expect(repo.chats(p.thread).single['reply_count'], 1);
      final more = request.rows('examples').first.object('params');
      m.input.text = more.str('question');
      await m.send();
      await until(() => repo.queue.isEmpty);
      final sent = link.calls
          .where((c) => c.$1 == 'agent.history.side.ask')
          .toList();
      expect(sent.first.$2, pending);
      expect(sent.last.$2, {...more, 'request_id': sent.last.$2['request_id']});
      link.intercept = (method, params) async =>
          method == 'agent.history.side.list' ? {'chats': <Json>[]} : null;
      link.changes.add(
        Change(
          samples('events').firstWhere((e) => e['method'] == 'side.changed'),
        ),
      );
      await until(() => repo.chats(p.thread).isEmpty);
      expect(m.messages, isEmpty);
    },
  );

  test('a second side question waits for the answer to the first', () async {
    final link = FakeLink();
    final repo = PhoneRepository(link, MemoryCache())
      ..options['haptics'] = false;
    addTearDown(repo.dispose);
    final follow = fixture('agent.history.side.ask')
        .rows('examples')
        .first
        .object('params');
    final id = follow.str('chat_id');
    var asked = 0, running = false;
    link.intercept = (method, p) async {
      if (method == 'agent.history.side.ask') {
        if (running) throw const LinkError('invalid');
        running = true;
        asked++;
        return {'chat_id': id};
      }
      if (method == 'agent.history.side.read') {
        return {
          'messages': [
            {'id': asked, 'state': running ? 'running' : 'done'},
          ],
        };
      }
      return null;
    };
    for (final request in ['one', 'two']) {
      repo.queue[request] = {...follow, 'request_id': request};
    }
    await repo.pair('{}');
    link.connect();
    await until(() => repo.replies(follow.thread, id).lastOrNull?['id'] == 1);
    expect(repo.queue.keys, ['two']);
    expect(repo.failed, isEmpty);
    running = false;
    link.changes.add(
      Change(
        samples('events').firstWhere((e) => e['method'] == 'side.changed'),
      ),
    );
    await until(() => repo.queue.isEmpty);
    expect(asked, 2);
  });

  test('words still being saved when the app closes are no error', () async {
    final repo = PhoneRepository(FakeLink(), MemoryCache())..paired = true;
    final saved = repo.sideDraft(
      (member: 7, conversation: 42),
      'new',
      {'text': 'When?'},
    );
    repo.dispose();
    await saved;
  });

  test('each quoted message keeps the words begun about it', () {
    final repo = PhoneRepository(FakeLink(), MemoryCache())..paired = true;
    addTearDown(repo.dispose);
    const thread = (member: 7, conversation: 42);
    SideModel open(String words) =>
        SideModel(repo, thread, {}, {'author': 'Ada', 'text': words});
    open('Ferry')
      ..input.text = 'When?'
      ..dispose();
    open('Train')
      ..input.text = 'Where?'
      ..dispose();
    for (final (words, kept) in [('Ferry', 'When?'), ('Train', 'Where?')]) {
      final model = open(words);
      expect(model.input.text, kept);
      model.dispose();
    }
  });
}
