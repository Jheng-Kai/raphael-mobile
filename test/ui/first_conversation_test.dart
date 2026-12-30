import 'package:flutter_test/flutter_test.dart';
import 'package:raphael_mobile/data/models/wire.dart';
import 'package:raphael_mobile/data/repositories/phone_repository.dart';
import 'package:raphael_mobile/ui/conversation/conversation_model.dart';

import '../fake_link.dart';

void main() {
  test('the first delivered turn binds its open conversation and subsequent events', () async {
    final real = fixture('agent.history.list')
        .object('result')
        .rows('turns')
        .first;
    final link = FakeLink();
    final repo = PhoneRepository(link, MemoryCache())
      ..options['haptics'] = false;
    addTearDown(repo.dispose);
    var sent = false, done = false;
    link.intercept = (method, p) async {
      if (method == 'members.list') {
        return {
          'members': [
            {
              ...fixture('members.list').object('result').rows('members').first,
              'main_conversation_id': null,
              'activity': 'idle',
            },
          ],
        };
      }
      if (method == 'conversations.list' && !sent) return {'conversations': []};
      if (method == 'agent_ask_text') {
        sent = true;
        return fixture(method).object('result');
      }
      if (method == 'agent.history.list') {
        if (sent) expect(p['conversation_id'], 42);
        return {
          'turns': [
            if (sent) {...real, 'status': done ? 'done' : 'running'},
          ],
        };
      }
      return null;
    };
    await repo.pair('{}');
    link.connect();
    await until(() => repo.waiting.isNotEmpty);
    final model = ConversationModel(repo, repo.members.single);
    addTearDown(model.dispose);
    await until(() => link.calls.any((c) => c.$1 == 'members.read'));
    model.input.text = 'First';
    await model.send();
    await until(() => repo.queue.isEmpty);
    expect(model.thread, real.thread);
    expect(repo.viewing, real.thread);
    expect(model.turns.single.active, isTrue);
    done = true;
    link.changes.add(Change(samples('events').first));
    await until(() => !model.working);
    expect(model.turns.single.id, 91);
  });
}
