part of 'phone_repository.dart';

extension History on PhoneRepository {
  Future<void> _sync() async {
    for (final part in [
      _preferences,
      _members,
      _rooms,
      _questions,
      refreshTasks,
      _reconcile,
      _activeChoices,
      if (sides.isNotEmpty) _refreshSides,
    ]) {
      try {
        await part();
      } catch (error, stack) {
        if (error is LinkError && error.transient) rethrow;
        _report(error, stack);
      }
    }
  }

  Future<void> _change(Change change) async {
    final p = change.params;
    switch (change.method) {
      case 'proactive.changed':
        await refreshTasks();
      case 'side.changed':
        await _refreshSides();
      case 'models.changed':
        await _activeChoices();
      case 'settings.changed':
        await _preferences();
      case 'members.changed':
        await _members();
      case 'rooms.changed':
        await _rooms();
        final open = viewing;
        if (open != null && open.group && -open.member == p['room_id']) {
          await _roomPage(open);
          await markRead(open);
        }
      case 'agent.turn':
        final thread = p.thread;
        final id = p.number('turn_id');
        if (viewing == thread ||
            history.containsKey(thread) ||
            id != 0 &&
                await _cache.record('turns', '${thread.key}/$id') != null) {
          await _history(thread, turn: id == 0 ? null : id);
          await markRead(thread);
        }
      case 'routines.changed':
        await _profile(p.number('member_id'), 'routines.list');
      case 'conversations.changed':
        await _threads(p.number('member_id'));
      case 'agent.question':
        await _questionChange(background: false);
      case 'background.waiting':
        await _questionChange(background: true);
      case 'resync':
        await _sync();
    }
  }

  Future<void> _members() async {
    final result = await _read('members.list');
    final next = Member.read(result);
    final ids = result.rows('members').map((m) => m.number('id')).toSet();
    _listed = ids;
    _removed.removeWhere(
      (t) => !t.group && t.conversation == 0 && ids.contains(t.member),
    );
    final removed = members
        .map((m) => m.id)
        .where((id) => !ids.contains(id))
        .toSet();
    members = next;
    for (final m in members) {
      final placeholder = (member: m.id, conversation: 0);
      if (m.thread.conversation != 0 &&
          (viewing == placeholder ||
              history.containsKey(placeholder) ||
              drafts.containsKey(placeholder.key))) {
        await _bindFirst(m.thread);
      }
    }
    if (removed.isNotEmpty) {
      await _prune((t) => removed.contains(t.member));
      await _trimProfiles(removed, {}, {});
      conversations.removeWhere((id, _) => removed.contains(id));
    }
    loaded = true;
    changed();
    await _cache.put('list', 'members', result);
    for (final id in _revisions.keys.toList()) {
      if (!members.any((m) => m.id == id && m.avatar.startsWith('file:'))) {
        pictures.remove(id);
        _revisions.remove(id);
        await _cache.remove('pictures', id.toString());
        changed();
      }
    }
    for (final m in members) {
      final rev = m.data.str('avatar_rev');
      if (rev.isEmpty || !m.avatar.startsWith('file:')) continue;
      final key = m.id.toString();
      if (_revisions[m.id] == rev) continue;
      final result = await _read('members.picture', {
        'id': m.id,
        'kind': 'avatar',
      });
      final url = result.str('url');
      if (!url.startsWith('data:image/') || !url.contains(';base64,')) continue;
      final data = url.split(',').last;
      pictures[m.id] = base64Decode(data);
      _revisions[m.id] = rev;
      await _cache.put('pictures', key, {'rev': rev, 'data': data});
      changed();
    }
  }

  Future<void> _threads(int member, {Map<Thread, List<int>>? index}) async {
    final result = await _read('conversations.list', {'member_id': member});
    final rows = result.rows('conversations');
    conversations[member] = rows;
    final valid = rows.map((c) => c['id']).toSet();
    _removed.removeWhere(
      (t) => t.member == member && valid.contains(t.conversation),
    );
    await _trimProfiles({}, {
      for (final f in profiles[member]?.rows('files') ?? <Json>[])
        if (!valid.contains(f['conversation_id'])) f.number('conversation_id'),
    }, {});
    await _prune(
      (t) =>
          t.member == member &&
          !isTask(t) &&
          t.conversation != 0 &&
          !rows.any((c) => c['id'] == t.conversation),
      index: index,
    );
    changed();
  }

  Thread resolved(Thread t) =>
      t.group || t.conversation != 0 ? t : member(t.member)?.thread ?? t;

  Future<void> _bindFirst(Thread thread) async {
    final old = (member: thread.member, conversation: 0);
    if (thread.group || thread.conversation == 0 || !available(old)) return;
    final person = member(thread.member);
    if (person == null) return;
    if (person.thread == old) {
      final updated = Member({
        ...person.data,
        'main_conversation_id': thread.conversation,
      });
      members = [
        for (final m in members)
          if (m.id == thread.member) updated else m,
      ];
    }
    if (viewing == old) viewing = thread;
    if (!available(thread)) conversations.remove(thread.member);
    final turns = history.remove(old);
    if (turns != null) history.putIfAbsent(thread, () => turns);
    _older.remove(old);
    final draft = drafts.remove(old.key);
    if (draft != null) {
      drafts.putIfAbsent(thread.key, () => draft);
      await _cache.transaction(() async {
        await _cache.put('drafts', thread.key, drafts[thread.key]!);
        await _cache.remove('drafts', old.key);
      });
    }
    changed();
  }

  bool canWatch(Thread thread) =>
      online &&
      !thread.group &&
      conversations[thread.member]?.any(
            (row) =>
                row['id'] == thread.conversation &&
                row['viewer_available'] == true,
          ) ==
          true;

  int? unreadAt(Member person, Thread thread) {
    if (person.unread) {
      if (thread.group) {
        final id = person.data['first_unread_id'];
        if (id is int) return id;
      } else {
        final row = person.data
            .rows('unread_threads')
            .where((r) => r['conversation_id'] == thread.conversation)
            .firstOrNull;
        if (row != null) {
          return row['from'] as int? ?? markers[thread.key]?['id'] as int?;
        }
      }
    }
    return markers[thread.key]?['id'] as int?;
  }

  void enter(Thread thread, {int? around, int? firstUnread}) {
    if (!available(thread)) return;
    viewing = thread;
    _schedule(() async {
      if (_around case final last?) _older.remove(last.thread);
      _around = around == null ? null : (thread: thread, id: around);
      if (!history.containsKey(thread) || around != null) {
        await _loadPage(thread, around: around);
      }
      if (!online || viewing != thread) return;
      try {
        await _history(thread, around: around);
        thread = resolved(thread);
        while (around == null &&
            firstUnread != null &&
            viewing == thread &&
            (history[thread]?.firstOrNull?.id ?? 0) > firstUnread &&
            _older[thread] != null) {
          await _history(thread, before: _older[thread]);
        }
        await markRead(thread);
      } finally {
        if (viewing == thread && !thread.group && !isTask(thread)) {
          await _threads(thread.member);
        }
      }
    }, local: true);
  }

  Future<void> _loadPage(Thread thread, {int? before, int? around}) async {
    final generation = _generation;
    final page = await _cache.page(thread, before: before, around: around);
    if (thread.group) {
      final parent = await _cache.record('parents', thread.key);
      if (parent != null && generation == _generation) {
        parents[thread] = Turn(parent);
      }
    }
    if (generation != _generation) return;
    final cached = {
      for (final t in page) t.id: t,
      for (final t in history[thread] ?? <Turn>[]) t.id: t,
    };
    if (cached.isNotEmpty || !online) {
      history[thread] = cached.values.toList()
        ..sort((a, b) => a.id.compareTo(b.id));
      changed();
    }
  }

  Future<List<Turn>> search(String query) => _cache.search(query);

  void visibility(bool active) {
    if (active == foreground) return;
    foreground = active;
    changed();
    final thread = viewing;
    if (active && thread != null) _schedule(() => markRead(thread));
  }

  Future<void> unread(Thread thread, int id) async {
    viewing = null;
    try {
      if (thread.group) {
        await _read('rooms.update', {
          'room_id': -thread.member,
          'unread': true,
        });
        readThrough.removeWhere((t, _) => t.member == thread.member);
      } else {
        await _read('members.unread', {'id': thread.member});
      }
      markers[thread.key] = {'id': id};
      await _cache.put('markers', thread.key, {'id': id});
      if (thread.group) {
        await _rooms();
      } else {
        await _members();
      }
    } on LinkError {
      viewing = thread;
      rethrow;
    }
  }

  Future<void> markRead(Thread thread) async {
    if (viewing == thread && foreground) {
      if (markers.remove(thread.key) != null) {
        await _cache.remove('markers', thread.key);
      }
      if (thread.group) return readRoom(thread);
      await _read('members.read', {
        'id': thread.member,
        if (thread.conversation != 0) 'conversation_id': thread.conversation,
      });
    }
  }

  void older(Thread thread) {
    final first = history[thread]?.firstOrNull;
    if (first == null ||
        online && _older.containsKey(thread) && _older[thread] == null) {
      return;
    }
    _schedule(() async {
      if (history[thread]?.firstOrNull?.id != first.id) return;
      await _loadPage(thread, before: first.id);
      if (online) await _history(thread, before: _older[thread] ?? first.id);
    }, local: true);
  }

  int _join(Thread thread, int? before, int start) {
    final joined =
        _older.containsKey(thread) &&
        history[thread]?.any((t) => t.id >= start) == true;
    if (before == null && (_around?.thread == thread || joined)) return 0;
    _older[thread] = start == 0 ? null : start;
    return start;
  }

  Future<bool> _keepTurns(
    Thread thread,
    List<Turn> items,
    Set<int> removed,
    int start,
  ) async {
    final generation = _generation;
    await _cache.transaction(() async {
      for (final id in removed) {
        await _removeTurn(thread, id);
      }
      for (final t in items) {
        await _cache.put('turns', '${thread.key}/${t.id}', t.data);
      }
    });
    if (generation != _generation || !available(thread)) return false;
    final turns = {
      for (final t in history[thread] ?? <Turn>[])
        if (t.id >= start && !removed.contains(t.id)) t.id: t,
      for (final t in items) t.id: t,
    };
    history[thread] = turns.values.toList()
      ..sort((a, b) => a.id.compareTo(b.id));
    changed();
    return true;
  }

  Future<void> _history(
    Thread thread, {
    int? turn,
    int? before,
    int? around,
  }) async {
    if (thread.group) return _roomPage(thread, before: before, around: around);
    if (turn != null && !history.containsKey(thread)) await _loadPage(thread);
    final previous = history[thread] ?? [];
    int? after = turn != null
        ? _around?.thread == thread
              ? turn
              : previous.lastOrNull?.id ?? turn
        : before != null || around != null || !_older.containsKey(thread)
        ? null
        : previous.lastOrNull?.id;
    final selected = turn != null
        ? [turn]
        : [
            for (final t in previous)
              if (after != null && t.active) t.id,
          ];
    do {
      final result = await _read('agent.history.list', {
        ...thread.params,
        'before_id': ?before,
        'around_id': ?around,
        'after_id': ?after,
        if (selected.isNotEmpty) 'turn_ids': selected.take(50).toList(),
      });
      final items = Turn.read(result)
          .where(
            (t) =>
                t.thread.member == thread.member &&
                (thread.conversation == 0 || t.thread == thread),
          )
          .toList();
      if (thread.conversation == 0 && items.isNotEmpty) {
        final assigned = items.first.thread;
        if (assigned.conversation != 0 &&
            items.every((t) => t.thread == assigned)) {
          await _bindFirst(assigned);
          thread = assigned;
        }
      }
      if (!available(thread)) return;
      final removed = result.list('removed_ids').whereType<int>().toSet();
      var start = 0;
      if (around != null && items.isNotEmpty) {
        _older[thread] = items.map((t) => t.id).reduce(min);
      }
      if (result['delta'] != true && turn == null && around == null) {
        final oldest = result.number('next_before_id');
        start = _join(thread, before, oldest);
        final present = items.map((t) => t.id).toSet();
        removed.addAll(
          previous
              .where(
                (t) =>
                    t.id >= oldest &&
                    (before == null || t.id < before) &&
                    !present.contains(t.id),
              )
              .map((t) => t.id),
        );
      }
      if (!await _keepTurns(thread, items, removed, start)) return;
      final next = result.number('next_after_id');
      selected.removeRange(0, min(selected.length, 50));
      if (result['has_more'] == true && next > (after ?? 0)) {
        after = next;
      } else if (selected.isEmpty) {
        break;
      }
    } while (true);
  }

  Future<void> react(Turn turn, String key, String emoji) async {
    if (turn.thread.group) {
      await _read('rooms.react', {
        'room_id': -turn.thread.member,
        'message_id': turn.id,
        'emoji': emoji,
        'active': !turn.data.list('reactions').contains(emoji),
      });
      final thread = viewing;
      if (thread != null && thread.member == turn.thread.member) {
        _schedule(() => _roomPage(thread, around: turn.id));
      }
      return;
    }
    final result = await _read('agent.react', {
      ...turn.thread.params,
      'turn_id': turn.id,
      'message_key': key,
      'emoji': emoji,
      'active': !turn.data.object('reactions').list(key).contains(emoji),
    });
    if (result['ok'] == true) {
      _schedule(() => _history(turn.thread, turn: turn.id));
    }
  }

  Future<void> stopRoom(Thread thread) async {
    await _read('rooms.stop', thread.params);
  }

  Future<void> stop(Turn turn) async {
    await _read('agent.history.stop', {
      'member_id': turn.thread.member,
      'session_id': turn.data.str('session_id'),
      'turn_id': turn.id,
    });
  }
}
