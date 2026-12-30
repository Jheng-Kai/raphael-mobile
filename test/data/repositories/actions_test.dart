import 'package:flutter_test/flutter_test.dart';
import 'package:raphael_mobile/data/models/wire.dart';
import 'package:raphael_mobile/data/repositories/phone_repository.dart';

import '../../fake_link.dart';

void main() {
  late FakeLink link;
  late PhoneRepository repo;
  setUp(() {
    link = FakeLink();
    repo = PhoneRepository(link, MemoryCache())
      ..state = LinkState.connected
      ..paired = true;
    addTearDown(repo.dispose);
  });
  Json asked(String method) => link.calls.singleWhere((c) => c.$1 == method).$2;

  test('stop names the exact work of a member or a group', () async {
    final member = fixture('agent.history.stop').object('params');
    await repo.stop(
      Turn({
        'id': member['turn_id'],
        'member_id': member['member_id'],
        'conversation_id': 42,
        'session_id': member['session_id'],
      }),
    );
    expect(asked('agent.history.stop'), member);
    await repo.stopRoom((member: -5, conversation: 8));
    expect(asked('rooms.stop'), fixture('rooms.stop')['params']);
  });

  test('every decision sends the shown action to its own method', () async {
    final task = fixture('background.answer');
    final question = fixture('agent_question_answer');
    final waiting = fixture('background.waiting.list')
        .object('result')
        .rows('waiting')
        .singleWhere((q) => q.containsKey('permission'));
    final cards = <(Json, bool, String, Object?)>[
      (
        {...waiting.object('permission'), 'task_id': waiting['task_id']},
        true,
        'background.answer',
        task['params'],
      ),
      (
        {...waiting.object('permission'), 'task_id': waiting['task_id']},
        false,
        'background.answer',
        task.rows('examples').single['params'],
      ),
      (
        fixture('agent_question_open').object('result').object('permission'),
        false,
        'agent_question_answer',
        question['params'],
      ),
      for (final (yes, method) in [
        (true, 'integrations.draft_send'),
        (false, 'integrations.draft_discard'),
      ])
        (
          {
            ...fixture(method).object('params'),
            'kind': 'email',
            'state': 'draft',
          },
          yes,
          method,
          fixture(method)['params'],
        ),
    ];
    for (final (card, yes, method, params) in cards) {
      link.calls.clear();
      expect(await repo.answer(card, yes), isTrue, reason: '$method $yes');
      expect(asked(method), params);
      await until(() => link.calls.last.$1 == 'background.waiting.list');
    }
  });
}
