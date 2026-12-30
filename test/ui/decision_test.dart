import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:raphael_mobile/data/models/wire.dart';
import 'package:raphael_mobile/data/repositories/phone_repository.dart';
import 'package:raphael_mobile/l10n/app_localizations.dart';
import 'package:raphael_mobile/ui/conversation/cards/card_view.dart';
import 'package:raphael_mobile/ui/conversation/conversation_model.dart';

import '../fake_link.dart';
import 'phone_app.dart';

void main() {
  testWidgets('a settled card says what the computer did with it', (
    tester,
  ) async {
    final repo = PhoneRepository(FakeLink(), MemoryCache());
    final model = ConversationModel.forCard(
      repo,
      Member({'id': 7, 'name': 'Mira'}),
    );
    final w = await AppLocalizations.delegate.load(const Locale('en'));
    final permission = fixture('agent_question_open')
        .object('result')
        .object('permission');
    final draft = {
      'id': 'draft',
      'kind': 'email',
      'to': 'reader@example.com',
      'body': 'Friday',
    };
    for (final (card, state, words) in [
      (permission, 'allowed', w.allowed),
      (permission, 'always', w.allowed),
      (permission, 'denied', w.cardsDenied),
      (permission, 'expired', w.expired),
      (draft, 'sending', w.sending),
      (draft, 'sent', w.sentTo('reader@example.com')),
      (draft, 'failed', w.sendUnknown),
      (draft, 'discarded', w.draftDiscarded),
    ]) {
      await tester.pumpWidget(
        phoneApp(
          repo,
          ChangeNotifierProvider.value(
            value: model,
            child: Scaffold(
              body: SingleChildScrollView(
                child: CardView({...card, 'state': state}),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(find.textContaining(words), findsOneWidget, reason: state);
      expect(find.byType(FilledButton), findsNothing, reason: state);
    }
    await tester.pumpWidget(const SizedBox.shrink());
    model.dispose();
    repo.dispose();
    await tester.pump();
  });
}
