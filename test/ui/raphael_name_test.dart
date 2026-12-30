import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raphael_mobile/app/theme.dart';
import 'package:raphael_mobile/data/models/wire.dart';
import 'package:raphael_mobile/data/repositories/phone_repository.dart';
import 'package:raphael_mobile/ui/conversation/conversation.dart';
import 'package:raphael_mobile/ui/members/home.dart';
import 'package:raphael_mobile/ui/members/member_fields.dart';
import 'package:raphael_mobile/ui/members/profile.dart';

import '../fake_link.dart';
import 'phone_app.dart';

void main() {
  setUpAll(loadArtwork);

  testWidgets(
    'Raphael has the phone\'s own name, whatever the computer calls it',
    (tester) async {
      final repo = PhoneRepository(FakeLink(), MemoryCache())
        ..paired = true
        ..loaded = true;
      final person = Member({
        'id': 0,
        'name': 'Desktop name',
        'main_conversation_id': 42,
        'activity': 'idle',
      });
      repo.members = [person];
      repo.history[person.thread] = [];
      for (final page in [
        const Home(),
        Conversation(person),
        Profile(person),
      ]) {
        await tester.pumpWidget(
          phoneApp(repo, page, locale: const Locale('zh', 'TW')),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('Desktop name'), findsNothing);
        expect(find.text('Raphael'), findsOneWidget);
      }
      expect(find.byType(MemberFields), findsNothing);
      expect(find.byType(PopupMenuButton<String>), findsNothing);
      expect(person.named('raph'), isTrue);
      expect(person.named('mira'), isFalse);
      await tester.pumpWidget(const SizedBox.shrink());
      repo.dispose();
      await tester.pump();
    },
  );
}
