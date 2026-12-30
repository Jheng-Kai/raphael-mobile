import 'package:flutter_test/flutter_test.dart';
import 'package:raphael_mobile/data/models/wire.dart';
import 'package:raphael_mobile/data/repositories/phone_repository.dart';

import '../../fake_link.dart';

void main() {
  test('model changes refresh only the open picker', () async {
    final link = FakeLink();
    final repo = PhoneRepository(link, MemoryCache());
    addTearDown(repo.dispose);
    await repo.pair('{}');
    link.connect();
    await until(() => repo.jobs.isNotEmpty);
    repo.choosingFor = 7;
    link.changes.add(
      Change(
        samples('events').firstWhere((e) => e['method'] == 'models.changed'),
      ),
    );
    await until(() => repo.choices(7).isNotEmpty);
    expect(link.calls.where((e) => e.$1 == 'members.models').single.$2, {
      'member_id': 7,
    });
  });
  test(
    'model selection uses only references offered by available providers',
    () async {
      final link = FakeLink();
      final repo = PhoneRepository(link, MemoryCache())
        ..paired = true
        ..state = LinkState.connected
        ..members = Member.read(fixture('members.list').object('result'));
      addTearDown(repo.dispose);
      await repo.readChoices(7);
      for (final ref in [
        '@studio:brush',
        '@studio:atlas',
        '@studio:atlas?effort=max',
      ]) {
        await expectLater(repo.selectModel(7, ref), throwsA(isA<LinkError>()));
      }
      expect(link.calls, hasLength(1));
      final choice = fixture('members.set_model').object('params');
      await repo.selectModel(7, choice.str('model'));
      expect(link.calls.last.$1, 'members.set_model');
      expect(link.calls.last.$2, choice);
      expect(repo.choices(7)['current'], choice['model']);
    },
  );
}
