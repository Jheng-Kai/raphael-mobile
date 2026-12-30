part of 'phone_repository.dart';

extension Questions on PhoneRepository {
  Future<void> _questions({
    bool foreground = true,
    bool background = true,
  }) async {
    if (foreground) current = await _read('agent_question_open');
    if (background) {
      waiting = (await _read('background.waiting.list')).rows('waiting');
    }
    changed();
  }

  Future<void> _questionChange({required bool background}) async {
    final previous = background ? waiting : [current];
    await _questions(foreground: !background, background: background);
    final next = background ? waiting : [current];
    final closed = {
      for (final card in previous)
        if (card['id'] != null && !next.any((q) => q['id'] == card['id']))
          card['id'],
    };
    await _reload(closed);
  }

  Future<void> _reload(Set<Object?> cards) async {
    final thread = viewing;
    for (final turn in [...?history[thread]]) {
      if (turn.cards.any((card) => cards.contains(card['id']))) {
        await _history(thread!, turn: turn.id);
      }
    }
  }

  Thread? notice(Member person) {
    for (final q in [current, ...waiting]) {
      if (q.isEmpty) continue;
      if (person is Room) {
        if (q['room_id'] == person.id) {
          return q['thread_id'] == null ? person.thread : q.thread;
        }
      } else if (q['room_id'] == null && q['member_id'] == person.id) {
        return q['conversation_id'] == null ? person.thread : q.thread;
      }
    }
    return null;
  }

  List<Json> extra(Thread thread) {
    final ids = {
      for (final t in history[thread] ?? <Turn>[])
        for (final c in t.cards) c['id'],
    };
    return [
      for (final q in [current, ...waiting])
        if (q.isNotEmpty &&
            (thread.group
                ? q['room_id'] == -thread.member &&
                      (q['thread_id'] == null ||
                          q['thread_id'] == thread.conversation ||
                          q['thread_id'] ==
                              history[thread]?.lastOrNull?.data['thread_id'])
                : q['room_id'] == null &&
                      q['member_id'] == thread.member &&
                      (q['conversation_id'] == null || q.thread == thread)) &&
            !ids.contains(q['id']))
          q['permission'] == null
              ? q
              : {
                  ...q.object('permission'),
                  if (q.containsKey('task_id')) 'task_id': q['task_id'],
                },
    ];
  }

  bool deciding(String id) => _deciding.contains(id);

  Future<bool> answer(Json card, Object? answer) async {
    final id = card.str('id');
    if (card['kind'] == 'ask_owner') {
      if (card['state'] != 'asked' || answer == null && card['skip'] != true) {
        return false;
      }
    } else {
      final draft =
          {'email', 'slack'}.contains(card['kind']) && card['state'] == 'draft';
      final permission =
          card.object('facts').isNotEmpty &&
          card['state'] == 'pending' &&
          !card.containsKey('kind');
      if (!draft && !permission ||
          !RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(card.str('digest'))) {
        return false;
      }
    }
    if (!online ||
        id.isEmpty ||
        card['open_computer'] == true ||
        !_deciding.add(id)) {
      return false;
    }
    changed();
    try {
      if (card['kind'] == 'ask_owner') {
        final result = await _read('owner_questions.answer', {
          'id': id,
          if (answer == null) 'skip': true else 'answer': answer,
        });
        if (result['accepted'] == false) return false;
      } else {
        final digest = card.str('digest');
        if (answer is! bool) return false;
        if (card['state'] == 'draft') {
          await _read(
            answer ? 'integrations.draft_send' : 'integrations.draft_discard',
            {'id': id, 'digest': digest},
          );
        } else if (card['source'] == 'background') {
          await _read('background.answer', {
            'task_id': card['task_id'],
            'question_id': id,
            'approved': answer,
            'digest': digest,
          });
        } else if (card['source'] == 'ask') {
          await _read('agent_question_answer', {
            'id': id,
            'digest': digest,
            'approved': answer,
          });
        } else {
          return false;
        }
      }
      return true;
    } on LinkError {
      return false;
    } finally {
      _deciding.remove(id);
      changed();
      _schedule(() async {
        await _questions();
        await _reload({id});
      });
    }
  }
}
