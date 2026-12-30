import 'package:flutter_test/flutter_test.dart';
import 'package:raphael_mobile/data/models/wire.dart';
import 'package:raphael_mobile/data/repositories/phone_repository.dart';
import 'package:raphael_mobile/ui/groups/group_model.dart';

import '../fake_link.dart';

void main() {
  test(
    'a group keeps its lead and never uses a private outbox address',
    () async {
      final link = FakeLink(),
          repo = PhoneRepository(link, MemoryCache())
            ..state = LinkState.connected
            ..paired = true
            ..members = [
              for (final m in Member.read(
                fixture('members.list').object('result'),
              ))
                Member({...m.data, 'chief': m.id == 7}),
            ];
      final m = GroupModel(repo, null)
        ..toggle(7)
        ..toggle(8);
      final r = (await m.save())!;
      expect(repo.participants(r).map((p) => p.id), [7, 8]);
      expect(r.thread.params, {'room_id': 5, 'thread_id': 8});
      expect(link.calls.first.$2['member_ids'], [7, 8]);
      expect(link.calls.first.$2['request_id'], m.request);
      repo.state = LinkState.offline;
      await repo.send(r.thread, {'text': 'Boat'});
      expect(repo.queue.values.single.thread, r.thread);
      expect(repo.queue.values.single.containsKey('member_id'), isFalse);
      m.dispose();
      repo.dispose();
    },
  );
}
