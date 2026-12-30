import 'package:flutter_test/flutter_test.dart';
import 'package:raphael_mobile/data/models/wire.dart';
import 'package:raphael_mobile/data/repositories/phone_repository.dart';
import 'package:raphael_mobile/ui/conversation/conversation_model.dart';
import 'package:raphael_mobile/ui/members/home_model.dart';
import 'package:raphael_mobile/ui/members/profile_model.dart';
import 'package:raphael_mobile/ui/members/search_model.dart';
import 'package:raphael_mobile/ui/pairing/pairing_model.dart';
import 'package:raphael_mobile/ui/settings/settings_model.dart';

import '../fake_link.dart';

void main() {
  test(
    'screen models share search, drafts, settings and pairing state',
    () async {
      final link = FakeLink()..openError = const LinkError('expired');
      final repo = PhoneRepository(link, MemoryCache());
      final pair = PairingModel(repo);
      await pair.scan('{}');
      expect(pair.error, 'expired');
      repo.paired = true;
      repo.members = Member.read(fixture('members.list').object('result'));
      final home = HomeModel(repo);
      final m = home.pinned.single;
      final profile = ProfileModel(repo, m);
      expect(profile.member.title, 'Route planner');
      repo.history[m.thread] = Turn.read(
        fixture('agent.history.list').object('result'),
      );
      final search = SearchModel(repo);
      await search.search('ferry');
      expect(search.messages.single.$2.id, 91);
      final chat = ConversationModel(repo, m);
      chat.input.text = 'hello';
      expect(chat.ready, isTrue);
      expect(repo.drafts[m.thread.key]!['text'], 'hello');
      final settings = SettingsModel(repo);
      await settings.choose('haptics', false);
      await chat.send();
      expect(chat.input.text, isEmpty);
      expect(chat.pending.single['text'], 'hello');
      for (final model in [pair, home, profile, search, chat, settings]) {
        model.dispose();
      }
      repo.dispose();
    },
  );
}
