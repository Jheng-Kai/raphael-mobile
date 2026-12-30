import 'package:flutter_test/flutter_test.dart';
import 'package:raphael_mobile/data/models/wire.dart';
import 'package:raphael_mobile/data/repositories/phone_repository.dart';
import 'package:raphael_mobile/data/services/cache.dart';

import '../../fake_link.dart';

void main() {
  const thread = (member: 7, conversation: 42);
  const group = (member: -5, conversation: 8);
  late FakeLink link;
  late Cache cache;
  late PhoneRepository repo;
  Json row(int id, [Thread at = thread]) => {
    'id': id,
    ...at.params,
    'arrival_id': id,
    'status': 'done',
    'text': '$id',
  };
  List<int> shown([Thread at = thread]) => [
    for (final t in repo.history[at] ?? <Turn>[]) t.id,
  ];
  Future<void> keep(List<int> ids) async {
    for (final id in ids) {
      await cache.put('turns', '${thread.key}/$id', row(id));
    }
  }

  void serve(int count) => link.intercept = (method, p) async {
    final all = [for (var i = 1; i <= count; i++) i];
    if (method == 'agent.history.list') {
      final before = p['before_id'] as int?, after = p['after_id'] as int?;
      final around = p['around_id'] as int?;
      if (after != null) {
        final wanted = p.list('turn_ids');
        return {
          'delta': true,
          'turns': [
            for (final i in all)
              if (i > after || wanted.contains(i)) row(i),
          ],
        };
      }
      final ids = around != null
          ? all.where((i) => (i - around).abs() < 2).toList()
          : all.where((i) => before == null || i < before).toList();
      final page = ids.length < 3 ? ids : ids.sublist(ids.length - 2);
      return {
        'turns': [for (final i in around == null ? page : ids) row(i)],
        'oldest': page.first == 1,
        if (page.first != 1) 'next_before_id': page.first,
      };
    }
    if (method == 'rooms.messages') {
      if (p.containsKey('around_id')) throw const LinkError('invalid');
      final before = p['before'] as int?;
      final ids = all.where((i) => before == null || i < before).toList();
      final page = ids.length < 3 ? ids : ids.sublist(ids.length - 2);
      return {
        'messages': [for (final i in page) row(i, group)],
        'oldest': page.first == 1,
      };
    }
    if (method == 'agent_ask_text') return {'turn_id': count};
    return null;
  };

  setUp(() {
    link = FakeLink();
    cache = MemoryCache();
    repo = PhoneRepository(link, cache)
      ..paired = true
      ..foreground = true
      ..state = LinkState.connected
      ..members = Member.read(fixture('members.list').object('result'))
      ..rooms = Room.readList(fixture('rooms.list').object('result'));
  });
  tearDown(() => repo.dispose());

  test(
    'a message sent from a closed chat joins the ones on the phone',
    () async {
      await keep([1, 2, 3]);
      serve(6);
      await repo.send(thread, {'text': 'Hi'});
      await until(() => repo.queue.isEmpty);
      expect(shown(), [1, 2, 3, 4, 5, 6]);
    },
  );

  test('messages left by a search leave no gap in a chat', () async {
    await keep([1, 2, 8, 9]);
    serve(9);
    repo.enter(thread);
    await until(() => shown().length == 2);
    expect(shown(), [8, 9]);
    for (final first in [6, 4, 2, 1]) {
      repo.older(thread);
      await until(() => shown().first == first);
      expect(shown(), [for (var i = first; i < 10; i++) i]);
    }
    repo.enter(thread, around: 2);
    repo.enter(thread);
    await until(() => shown().first == 8);
    expect(shown(), [8, 9]);
  });

  test('the first unread message is reached without skipping any', () async {
    serve(9);
    repo.enter(thread, firstUnread: 5);
    await until(() => link.calls.last.$1 == 'conversations.list');
    expect(shown(), [4, 5, 6, 7, 8, 9]);
    repo.enter(group, firstUnread: 5);
    await until(() => link.calls.last.$1 == 'rooms.update');
    expect(shown(group), [4, 5, 6, 7, 8, 9]);
    expect(link.calls.last.$2['read_through'], 9);
  });

  test('a task answer is marked read in its own conversation', () async {
    final task = fixture('proactive.overview')
        .object('result')
        .rows('active')
        .first;
    repo.overview = fixture('proactive.overview').object('result');
    final chat = (member: 0, conversation: task.number('conversation_id'));
    repo.enter(chat);
    await until(() => link.calls.any((c) => c.$1 == 'members.read'));
    expect(link.calls.last.$2, {'id': 0, 'conversation_id': chat.conversation});
    final other = Member({
      'id': 0,
      'main_conversation_id': 3,
      'unread': true,
      'unread_from': 70,
      'unread_threads': [
        {'conversation_id': chat.conversation, 'from': 70},
      ],
    });
    expect(repo.unreadAt(other, other.thread), isNull);
  });

  test('a failed refresh does not hold back unsent messages', () async {
    serve(1);
    final errors = reported();
    final answer = link.intercept!;
    link.intercept = (method, p) {
      if (method == 'members.models') throw const LinkError('invalid');
      return answer(method, p);
    };
    repo
      ..paired = false
      ..choosingFor = 7;
    await repo.pair('{}');
    repo.queue['kept'] = {...thread.params, 'text': 'Hi', 'request_id': 'kept'};
    link.connect();
    await until(() => link.calls.any((c) => c.$1 == 'members.models'));
    await until(() => repo.queue.isEmpty);
    expect((errors.single as LinkError).code, 'invalid');
  });
}
