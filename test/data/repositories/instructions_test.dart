import 'package:flutter_test/flutter_test.dart';
import 'package:raphael_mobile/data/models/wire.dart';
import 'package:raphael_mobile/data/repositories/phone_repository.dart';
import 'package:raphael_mobile/ui/members/profile_model.dart';

import '../../fake_link.dart';

void main() {
  test(
    'member instructions display the computer revision after saving',
    () async {
      final link = FakeLink();
      final repo = PhoneRepository(link, MemoryCache())
        ..paired = true
        ..state = LinkState.connected
        ..members = Member.read(fixture('members.list').object('result'));
      addTearDown(repo.dispose);
      final model = ProfileModel(repo, repo.members.first);
      addTearDown(model.dispose);
      final params = fixture('members.update')
          .rows('examples')
          .firstWhere((v) => v.object('params').containsKey('instructions'))
          .object('params');
      model.change('instructions', params.str('instructions'));
      expect(await model.edit(model.changes), isTrue);
      expect(
        link.calls.singleWhere((c) => c.$1 == 'members.update').$2,
        params,
      );
      expect(
        model.info['instructions'],
        fixture('members.skills.list').object('result')['instructions'],
      );
      repo.state = LinkState.offline;
      expect(await model.edit(model.changes), isFalse);
    },
  );
}
