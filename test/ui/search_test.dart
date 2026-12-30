import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:raphael_mobile/data/models/wire.dart';
import 'package:raphael_mobile/data/repositories/phone_repository.dart';
import 'package:raphael_mobile/ui/members/search_model.dart';

import '../fake_link.dart';

void main() {
  test(
    'local hits survive a slow search and remote room results join once',
    () async {
      final cache = MemoryCache(), link = FakeLink(), reply = Completer<Json>();
      final repo = PhoneRepository(link, cache)
        ..paired = true
        ..state = LinkState.connected
        ..members = Member.read(fixture('members.list').object('result'))
        ..rooms = Room.readList(fixture('rooms.list').object('result'));
      final m = SearchModel(repo);
      link.intercept = (method, p) async =>
          method == 'messages.search' ? reply.future : null;
      final row = fixture('agent.history.list')
          .rows('examples')[1]
          .object('result')
          .rows('turns')
          .single;
      await cache.put('turns', '7/42/91', row);
      final pending = m.search('ferry');
      await until(() => m.messages.isNotEmpty);
      expect(m.messages.single.$2.id, 91);
      final search = fixture('messages.search');
      reply.complete({
        'hits': [
          ...search.object('result').rows('hits'),
          ...search.rows('examples').last.object('result').rows('hits'),
        ],
      });
      await pending;
      expect(m.messages.map((e) => e.$2.id), [91, 72]);
      m.choose(SearchFilter.groups);
      expect(m.results.single.member, isA<Room>());
      m.choose(SearchFilter.routines);
      expect(m.results.single.resource!['id'], 31);
      m.choose(SearchFilter.files);
      expect(m.results.single.resource!['name'], 'First ferry.md');
      expect(link.calls.map((c) => c.$1), ['messages.search']);
      m.dispose();
      repo.dispose();
    },
  );
}
