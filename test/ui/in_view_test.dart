import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:raphael_mobile/app/theme.dart';
import 'package:raphael_mobile/data/models/wire.dart';
import 'package:raphael_mobile/data/repositories/phone_repository.dart';
import 'package:raphael_mobile/l10n/app_localizations.dart';
import 'package:raphael_mobile/ui/conversation/conversation.dart';
import 'package:raphael_mobile/ui/conversation/in_view.dart';

import '../fake_link.dart';

void main() {
  setUpAll(loadArtwork);

  testWidgets('a chat is in view only while no page covers it', (tester) async {
    final repo = PhoneRepository(FakeLink(), MemoryCache());
    final person = Member({
      ...fixture('members.list').object('result').rows('members').first,
      'activity': 'idle',
    });
    repo.members = [person];
    repo.history[person.thread] = [];
    final keys = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      ChangeNotifierProvider<PhoneRepository>.value(
        value: repo,
        child: MaterialApp(
          navigatorKey: keys,
          navigatorObservers: [pages],
          theme: phoneTheme(Brightness.dark),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(),
        ),
      ),
    );
    Future<void> push(Widget page) async {
      keys.currentState!.push<void>(MaterialPageRoute(builder: (_) => page));
      await tester.pumpAndSettle();
    }

    Future<void> back() async {
      keys.currentState!.pop();
      await tester.pumpAndSettle();
    }

    await push(Conversation(person));
    expect(repo.viewing, person.thread);
    await push(const Scaffold());
    expect(repo.viewing, isNull);
    await push(Conversation(person));
    expect(repo.viewing, person.thread);
    await back();
    expect(repo.viewing, isNull);
    await back();
    expect(repo.viewing, person.thread);
    await push(Conversation(person));
    await back();
    expect(repo.viewing, person.thread);
    await back();
    expect(repo.viewing, isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    repo.dispose();
    await tester.pump();
  });
}
