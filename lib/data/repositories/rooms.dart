part of 'phone_repository.dart';

extension Rooms on PhoneRepository {
  Room? room(int id) => rooms.where((r) => r.id == id).firstOrNull;
  List<Member> participants(Room room) => [
    for (final id in room.ids) ?member(id),
  ];

  Future<void> _rooms() async {
    final reply = await _read('rooms.list');
    final next = Room.readList(reply);
    final removed = rooms.map((r) => r.id).toSet()
      ..removeAll(next.map((r) => r.id));
    rooms = next;
    if (removed.isNotEmpty) {
      await _prune((t) => t.group && removed.contains(-t.member));
    }
    await _cache.put('list', 'rooms', reply);
    changed();
  }

  Future<Room> saveRoom(
    List<int> ids, {
    Room? original,
    String? name,
    required String request,
  }) async {
    final reply = await _read(
      original == null ? 'rooms.create' : 'rooms.update',
      {
        if (original == null) 'request_id': request else 'room_id': original.id,
        if (name != null && name.trim().isNotEmpty) 'name': name.trim(),
        'member_ids': ids,
      },
    );
    final saved = Room(reply.object('room'));
    await _rooms();
    return room(saved.id) ?? saved;
  }

  Future<Thread> threadFor(Turn turn) async {
    final reply = await _read('rooms.thread_open', {
      'room_id': turn.data['room_id'],
      'message_id': turn.id,
    });
    return (
      member: turn.thread.member,
      conversation: reply.number('thread_id'),
    );
  }

  String newRequest() => _id();

  Future<void> _roomPage(Thread thread, {int? before, int? around}) async {
    final reply = await _read('rooms.messages', {
      ...thread.params,
      'before': ?before,
      'around_id': ?around,
    });
    if (!available(thread)) return;
    final parent = reply.object('parent');
    final items = reply
        .rows('messages')
        .where(
          (m) =>
              m['room_id'] == -thread.member &&
              (thread.conversation == 0 ||
                  thread.conversation == m['thread_id']),
        )
        .map(Turn.new)
        .toList();
    final present = items.map((t) => t.id).toSet();
    final oldest = reply['oldest'] == true || present.isEmpty
        ? 0
        : present.reduce(min);
    final missing = {
      if (around == null)
        for (final t in history[thread] ?? <Turn>[])
          if (t.id >= oldest &&
              (before == null || t.id < before) &&
              !present.contains(t.id))
            t.id,
    };
    var start = 0;
    if (around == null) {
      start = _join(thread, before, oldest);
    } else if (present.isNotEmpty) {
      _older[thread] = present.reduce(min);
    }
    if (parent.isNotEmpty) parents[thread] = Turn(parent);
    if (before == null && around == null) {
      if (reply.object('exchange')['state'] == 'running') {
        running.add(thread);
      } else {
        running.remove(thread);
      }
    }
    if (await _keepTurns(thread, items, missing, start) && parent.isNotEmpty) {
      await _cache.put('parents', thread.key, parent);
    }
  }

  Future<void> readRoom(Thread thread) async {
    final last = history[thread]
        ?.map((t) => t.data['arrival_id'] as int? ?? t.id)
        .fold<int?>(null, (a, b) => a == null ? b : max(a, b));
    if (last == null ||
        room(-thread.member)?.unread != true ||
        readThrough[thread] == last) {
      return;
    }
    await _read('rooms.update', {
      'room_id': -thread.member,
      'read': true,
      'read_through': last,
    });
    readThrough[thread] = last;
  }
}
