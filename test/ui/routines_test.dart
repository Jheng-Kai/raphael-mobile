import 'package:flutter_test/flutter_test.dart';
import 'package:raphael_mobile/data/models/wire.dart';
import 'package:raphael_mobile/data/repositories/phone_repository.dart';
import 'package:raphael_mobile/ui/members/routine_model.dart';

import '../fake_link.dart';

void main() {
  test(
    'saving an existing routine keeps its schedule and reloads the list',
    () async {
      final link = FakeLink(),
          repo = PhoneRepository(link, MemoryCache())
            ..state = LinkState.connected
            ..paired = true
            ..members = Member.read(fixture('members.list').object('result'));
      final routine = fixture('routines.list')
          .object('result')
          .rows('routines')
          .single;
      final m = RoutineModel(repo, repo.members.first, routine)
        ..enabled = false;
      expect(await m.save(), isTrue);
      expect(link.calls.first.$2['enabled'], isFalse);
      expect(link.calls.first.$2.containsKey('schedule'), isFalse);
      expect(link.calls.last.$1, 'routines.list');
      expect(await m.run(), isTrue);
      expect(link.calls[2].$2, fixture('routines.run')['params']);
      m.dispose();
      repo.dispose();
    },
  );
}
