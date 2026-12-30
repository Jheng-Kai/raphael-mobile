part of 'phone_repository.dart';

extension Reconcile on PhoneRepository {
  Set<Thread> _known(Map<Thread, List<int>> inventory) => {
    ...inventory.keys,
    ...history.keys,
    ?viewing,
    for (final key in {...drafts.keys, ...sides.keys})
      (
        member: int.parse(key.split('/').first),
        conversation: int.parse(key.split('/').last),
      ),
    for (final entry in queue.values) entry.thread,
  };

  Future<void> _reconcile() async {
    final index = await _cache.inventory();
    final anchors = await _cache.read('parents');
    for (final key in anchors.keys) {
      final ids = key.split('/').map(int.parse);
      index.putIfAbsent((member: ids.first, conversation: ids.last), () => []);
    }
    final threads = _known(index);
    final files = profiles.values.expand((p) => p.rows('files'));
    final requested = {
      'member_ids': <int>{
        ..._listed!,
        ...threads.where((t) => !t.group).map((t) => t.member),
      },
      'conversation_ids': <int>{
        ...files.map((f) => f.number('conversation_id')),
        for (final t in threads)
          if (!t.group && t.conversation != 0) t.conversation,
      },
      'room_ids': <int>{
        ...rooms.map((r) => r.id),
        for (final t in threads)
          if (t.group) -t.member,
      },
      'turn_ids': <int>{
        ...files.map((f) => f.number('turn_id')),
        for (final e in index.entries)
          if (!e.key.group) ...e.value,
      },
      'thread_ids': <int>{
        for (final t in threads)
          if (t.group && t.conversation != 0) t.conversation,
        for (final r in rooms)
          if (r.thread.conversation != 0) r.thread.conversation,
      },
      'message_ids': <int>{
        ...anchors.values.map((p) => p.number('id')),
        for (final e in index.entries)
          if (e.key.group) ...e.value,
      },
    };
    final gone = {for (final k in requested.keys) k: <int>{}};
    final batches = requested.map(
      (key, value) => MapEntry(key, value.toList()),
    );
    for (
      var offset = 0;
      batches.values.any((v) => v.length > offset);
      offset += 50
    ) {
      final reply = await _read('cache.removed', {
        for (final e in batches.entries)
          e.key: e.value.skip(offset).take(50).toList(),
      });
      for (final e in gone.entries) {
        e.value.addAll(
          reply.list(e.key).whereType<int>().where(requested[e.key]!.contains),
        );
      }
    }
    bool missing(Thread t) => t.group
        ? gone['thread_ids']!.contains(t.conversation) ||
              room(-t.member) == null ||
              gone['room_ids']!.contains(-t.member) ||
              gone['message_ids']!.contains(anchors[t.key]?['id'])
        : !isTask(t) && !_listed!.contains(t.member) ||
              gone['member_ids']!.contains(t.member) ||
              gone['conversation_ids']!.contains(t.conversation);
    await _cache.transaction(() async {
      await _trimProfiles(
        {
          ...gone['member_ids']!,
          ...profiles.keys.where((id) => !_listed!.contains(id)),
        },
        gone['conversation_ids']!,
        gone['turn_ids']!,
      );
      await _prune(missing, index: index);
      for (final e in index.entries) {
        if (missing(e.key)) continue;
        final deleted = gone[e.key.group ? 'message_ids' : 'turn_ids']!;
        for (final id in e.value.where(deleted.contains)) {
          await _removeTurn(e.key, id);
        }
        if (deleted.isNotEmpty && history.containsKey(e.key)) {
          history[e.key] = history[e.key]!
              .where((t) => !deleted.contains(t.id))
              .toList();
        }
      }
    });
    changed();
    final thread = viewing;
    if (thread != null) {
      if (!thread.group && !isTask(thread)) {
        await _threads(thread.member, index: index);
      }
      if (viewing == thread) {
        final around = _around;
        await _history(
          thread,
          around: around?.thread == thread ? around!.id : null,
        );
        await markRead(thread);
      }
    }
  }

  bool available(Thread t) =>
      !_removed.contains(t) &&
      (isTask(t) ||
          (t.group
              ? room(-t.member) != null
              : (_listed?.contains(t.member) != false) &&
                    (t.conversation == 0 ||
                        conversations[t.member]?.any(
                              (c) => c['id'] == t.conversation,
                            ) !=
                            false)));

  Future<void> _prune(
    bool Function(Thread) gone, {
    Map<Thread, List<int>>? index,
  }) async {
    index ??= await _cache.inventory();
    for (final t in _known(index).where(gone)) {
      cacheRevision++;
      _removed.add(t);
      _older.remove(t);
      history.remove(t);
      if (t.group) {
        parents.remove(t);
        running.remove(t);
        readThrough.remove(t);
        await _cache.remove('parents', t.key);
      }
      final draft = drafts.remove(t.key);
      final unsent = queue.values.where((q) => q.thread == t).toList();
      if (viewing == t) viewing = null;
      for (final id in index[t] ?? <int>[]) {
        await _removeTurn(t, id);
      }
      if (sides.remove(t.key) != null) {
        await _cache.remove('sides', t.key);
      }
      markers.remove(t.key);
      await _cache.remove('markers', t.key);
      await _cache.remove('drafts', t.key);
      for (final item in unsent) {
        queue.remove(item['request_id']);
        failed.remove(item['request_id']);
        await _cache.remove('outbox', item.str('request_id'));
      }
      for (final content in [?draft, ...unsent]) {
        for (final file in content.rows('attachments')) {
          await discard(file);
        }
      }
    }
  }

  Future<void> _removeTurn(Thread t, int id) async {
    final key = '${t.key}/$id';
    if (!t.group) await _trimProfiles({}, {}, {id});
    final row = await _cache.record('turns', key);
    if (row == null) return;
    cacheRevision++;
    final files = [
      ...row.rows('attachments'),
      ...row.rows('cards'),
      for (final m in row.rows('messages')) m.object('attachment'),
    ];
    for (final file in files) {
      final token = file.str('id');
      if (!_storedName.hasMatch(token)) continue;
      final dir = Directory(path.join(_cache.downloads.path, token));
      if (await dir.exists()) await dir.delete(recursive: true);
    }
    await _cache.remove('turns', key);
  }
}
