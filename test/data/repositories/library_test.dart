import 'package:flutter_test/flutter_test.dart';
import 'package:raphael_mobile/data/models/wire.dart';
import 'package:raphael_mobile/data/repositories/phone_repository.dart';

import '../../fake_link.dart';

void main() {
  test('a member library keeps files from every page', () async {
    final link = FakeLink();
    final repo = PhoneRepository(link, MemoryCache())
      ..paired = true
      ..state = LinkState.connected
      ..members = Member.read(fixture('members.list').object('result'));
    addTearDown(repo.dispose);
    final sample = fixture('members.library');
    final file = sample.object('result').rows('files').first;
    link.intercept = (method, p) async {
      if (method != 'members.library') return null;
      if (p['offset'] == null) {
        return {
          'files': [
            for (var i = 0; i < 100; i++) {...file, 'id': 'entry-$i'},
          ],
          'has_more': true,
        };
      }
      expect(p, sample.rows('examples').first['params']);
      return sample.rows('examples').first.object('result');
    };
    repo.loadProfile(7);
    await until(() => repo.profiles[7]?['files'] != null);
    expect(repo.profiles[7]!.rows('files'), hasLength(101));
    expect(repo.profiles[7]!.rows('files').last, file);
  });
}
