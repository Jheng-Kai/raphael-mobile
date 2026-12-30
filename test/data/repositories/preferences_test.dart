import 'package:flutter_test/flutter_test.dart';
import 'package:raphael_mobile/data/models/wire.dart';
import 'package:raphael_mobile/data/repositories/phone_repository.dart';

import '../../fake_link.dart';

void main() {
  test('shared settings follow both writers and reconnect', () async {
    final link = FakeLink()..record = '[]', cache = MemoryCache();
    final repo = PhoneRepository(link, cache);
    addTearDown(repo.dispose);
    final sample = fixture('settings.get').object('result').object('settings');
    var values = {...sample};
    final change = Change(
      samples('events').singleWhere((e) => e['method'] == 'settings.changed'),
    );
    link.intercept = (method, p) async {
      if (method == 'settings.set') {
        values = {...values, p.str('key'): p.str('value').trim()};
      }
      return method.startsWith('settings.')
          ? {
              'settings': {...values},
              'computer': 'Studio',
            }
          : null;
    };
    await cache.put('settings', 'shared', {...sample, 'owner_name': 'Offline'});
    await repo.start();
    expect(repo.shared['owner_name'], 'Offline');
    await expectLater(
      repo.setShared('owner_name', 'X'),
      throwsA(isA<LinkError>()),
    );
    await until(() => link.status.hasListener);
    link.connect();
    await until(() => repo.shared['owner_name'] == 'Mira');
    expect(repo.shared, sample);
    expect(repo.computer, 'Studio');
    await Future.wait([
      repo.setShared('owner_name', 'First'),
      repo.setShared('owner_name', ' Last '),
    ]);
    expect(values['owner_name'], 'Last');
    expect(repo.shared['owner_name'], 'Last');
    values['owner_name'] = 'Computer';
    link.changes.add(change);
    await until(() => repo.shared['owner_name'] == 'Computer');
    link.status.add(null);
    await until(() => !repo.online);
    values['owner_name'] = 'Away';
    expect(repo.shared['owner_name'], 'Computer');
    link.connect();
    await until(() => repo.shared['owner_name'] == 'Away');
    final kept = await cache.read('settings');
    expect(kept['shared'], repo.shared);
    expect(kept['computer'], {'name': 'Studio'});
    await repo.unpair();
    expect(repo.shared, isEmpty);
  });
}
