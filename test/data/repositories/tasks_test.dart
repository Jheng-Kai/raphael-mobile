import 'package:flutter_test/flutter_test.dart';
import 'package:raphael_mobile/data/models/wire.dart';
import 'package:raphael_mobile/data/repositories/phone_repository.dart';

import '../../fake_link.dart';

void main() {
  test(
    'task conversations survive resync and disappear with the task',
    () async {
      final link = FakeLink(), cache = MemoryCache();
      final repo = PhoneRepository(link, cache);
      addTearDown(repo.dispose);
      final task = fixture('proactive.task').object('result').object('task');
      final thread = (member: 0, conversation: task.number('conversation_id'));
      var removed = false;
      link.intercept = (method, p) async {
        if (method == 'proactive.overview' && removed) {
          return {'active': <Json>[], 'ended': <Json>[], 'proposals': <Json>[]};
        }
        if (method == 'agent.history.list' && p['member_id'] == 0) {
          return {
            'turns': [
              {'id': 101, ...thread.params, 'question': 'Plan'},
            ],
          };
        }
        return null;
      };
      await repo.pair('{}');
      link.connect();
      await until(() => repo.jobs.isNotEmpty);
      await repo.readTask(23);
      expect(repo.task(23), task);
      repo.enter(thread);
      await until(() => repo.history[thread]?.isNotEmpty == true);
      await repo.draft(thread, {'text': 'One'});
      link.changes.add(
        Change(samples('events').firstWhere((e) => e['method'] == 'resync')),
      );
      await until(
        () => link.calls.where((c) => c.$1 == 'proactive.overview').length == 2,
      );
      expect(repo.available(thread), isTrue);
      expect(repo.drafts[thread.key]?['text'], 'One');
      expect(repo.history[thread]!.single.question, 'Plan');
      final q = fixture('proactive.task')
          .rows('examples')
          .first
          .object('result')
          .object('task')
          .object('waiting');
      expect(repo.questionFor(q)?['task_id'], q['task_id']);
      expect(repo.questionFor({...q, 'task_id': 99}), isNull);
      removed = true;
      link.changes.add(
        Change(
          samples('events')
              .firstWhere((e) => e['method'] == 'proactive.changed'),
        ),
      );
      await until(() => repo.history[thread] == null);
      expect(await cache.read('tasks'), isEmpty);
      expect(repo.drafts[thread.key], isNull);
      expect(repo.available(thread), isFalse);
    },
  );
}
