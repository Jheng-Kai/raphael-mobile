import 'package:flutter_test/flutter_test.dart';
import 'package:raphael_mobile/data/models/wire.dart';
import 'package:raphael_mobile/data/repositories/phone_repository.dart';

import '../../fake_link.dart';

void main() {
  test(
    'first unread follows each computer cursor and manual marks reach the room',
    () async {
      final link = FakeLink(),
          repo = PhoneRepository(link, MemoryCache())
            ..state = LinkState.connected
            ..paired = true;
      addTearDown(repo.dispose);
      final person = Member.read(fixture('members.list').object('result'))
          .first;
      final room = Room.readList(fixture('rooms.list').object('result')).first;
      repo.rooms = [room];
      expect(repo.unreadAt(person, person.thread), 91);
      expect(repo.unreadAt(person, (member: 7, conversation: 43)), isNull);
      expect(repo.unreadAt(room, room.thread), 72);
      await repo.unread(room.thread, 74);
      expect(
        link.calls.first.$2,
        fixture('rooms.update').rows('examples').last['params'],
      );
      expect(repo.unreadAt(room, room.thread), 72);
      repo.waiting = fixture('background.waiting.list')
          .rows('examples')
          .first
          .object('result')
          .rows('waiting');
      expect(repo.notice(room), room.thread);
      expect(repo.notice(person), isNull);
      expect(repo.extra(room.thread).single['task_id'], 24);
      repo.waiting = fixture('background.waiting.list')
          .object('result')
          .rows('waiting');
      expect(repo.notice(person), person.thread);
      expect(repo.extra(person.thread).last['task_id'], 25);
      repo.history[room.thread] = [
        Turn({'id': 72, 'arrival_id': 104, ...room.thread.params}),
      ];
      await repo.readRoom(room.thread);
      expect(link.calls.last.$2['read_through'], 104);
    },
  );
  test('a group reply uses the returned thread and private unread uses only the member', () async {
    final link = FakeLink(),
        repo = PhoneRepository(link, MemoryCache())
          ..state = LinkState.connected
          ..paired = true;
    final message = Turn(
      fixture('rooms.messages').object('result').rows('messages').single,
    );
    final reply = await repo.threadFor(message);
    expect(link.calls.single.$2, fixture('rooms.thread_open')['params']);
    expect(
      reply.params,
      fixture('rooms.messages').rows('examples').first['params'],
    );
    await repo.unread((member: 7, conversation: 42), 91);
    expect(link.calls[1].$2, fixture('members.unread')['params']);
    expect(repo.markers['7/42']!['id'], 91);
    repo.dispose();
  });
}
