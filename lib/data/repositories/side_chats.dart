part of 'phone_repository.dart';

extension SideChats on PhoneRepository {
  static const maxQuestion = 16000;
  static const _newSide = 'quote:';
  static String draftKey(String id, Json quote) =>
      id.isEmpty ? '$_newSide${quote.str('text')}' : id;
  bool _answering(Thread t, String id) =>
      replies(t, id).lastOrNull?['state'] == 'running';
  bool sidesRead(Thread t) => sides[t.key]?.containsKey('chats') == true;
  List<Json> chats(Thread t) => sides[t.key]?.rows('chats') ?? [];
  List<Json> replies(Thread t, String id) =>
      sides[t.key]?.object('replies').object(id).rows('messages') ?? [];
  void loadSides(Thread t, {String? chat}) {
    if (t.group || t.conversation == 0 || !available(t)) return;
    _schedule(() => chat == null ? _sideList(t) : _sideRead(t, chat));
  }

  Future<void> _keepSides(Thread t, Json value) async {
    if (!available(t) || !paired) return;
    sides[t.key] = value;
    await _cache.put('sides', t.key, value);
    changed();
  }

  Future<void> _sideList(Thread t) async {
    final list = await _read('agent.history.side.list', t.params);
    final current = sides[t.key] ?? {};
    final kept = list.rows('chats').map((c) => c.str('chat_id')).toSet();
    final messages = {...current.object('replies')}
      ..removeWhere((id, _) => !kept.contains(id));
    final drafts = {...current.object('drafts')}
      ..removeWhere((id, _) => !id.startsWith(_newSide) && !kept.contains(id));
    await _keepSides(t, {
      'chats': list.rows('chats'),
      'replies': messages,
      'drafts': drafts,
    });
    if (openSide?.thread == t && kept.contains(openSide?.id)) {
      await _sideRead(t, openSide!.id);
    }
  }

  Future<void> _sideRead(Thread t, String id) async {
    final page = await _read('agent.history.side.read', {
      ...t.params,
      'chat_id': id,
    });
    final current = sides[t.key] ?? {};
    await _keepSides(t, {
      ...current,
      'replies': {...current.object('replies'), id: page},
    });
  }

  Future<void> _refreshSides() async {
    final thread = viewing;
    if (thread != null && !thread.group && thread.conversation != 0) {
      await _sideList(thread);
    }
    final open = openSide;
    if (open != null && open.thread != thread) await _sideList(open.thread);
    final asked = {
      for (final q in queue.values)
        if (q.str('chat_id').isNotEmpty) (q.thread, q.str('chat_id')),
    };
    for (final (t, id) in asked) {
      if (id != open?.id) await _sideRead(t, id);
    }
    if (asked.isNotEmpty) _sendQueued();
  }

  Future<void> sideDraft(Thread t, String id, Json value) {
    final current = sides[t.key] ?? {};
    return _keepSides(t, {
      ...current,
      'drafts': {
        for (final e in current.object('drafts').entries)
          if (e.key != id) e.key: e.value,
        if (value.str('text').isNotEmpty) id: value,
      },
    });
  }

  Future<void> askSide(
    Thread t,
    String request,
    String id,
    Json quote,
    String question,
  ) async {
    if (question.runes.length > maxQuestion) throw const LinkError('oversized');
    if (!paired ||
        !available(t) ||
        t.group ||
        t.conversation == 0 ||
        question.trim().isEmpty) {
      throw const LinkError('invalid');
    }
    final item = {
      ...t.params,
      'request_id': request,
      'question': question,
      if (id.isEmpty) 'quote': quote else 'chat_id': id,
    };
    final generation = _generation;
    await _cache.transaction(() async {
      await _cache.put('outbox', request, item);
      await sideDraft(t, draftKey(id, quote), {});
    });
    if (generation != _generation) return;
    queue[request] = item;
    changed();
    _sendQueued();
  }

  Future<void> _deliverSide(String request, Json item) async {
    final result = await _read('agent.history.side.ask', item);
    final id = result.str('chat_id');
    if (id.isEmpty) throw const LinkError('invalid');
    final t = item.thread;
    if (openSide?.request == request) {
      openSide = (thread: t, id: id, request: request);
    }
    await _cache.remove('outbox', request);
    queue.remove(request);
    changed();
    _schedule(() async {
      await _sideList(t);
      if (openSide?.id != id) await _sideRead(t, id);
    });
  }
}
