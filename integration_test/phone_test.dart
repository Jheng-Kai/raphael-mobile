import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:provider/provider.dart';
import 'package:raphael_mobile/data/models/wire.dart';
import 'package:raphael_mobile/data/repositories/phone_repository.dart';
import 'package:raphael_mobile/main.dart' as app;
import 'package:raphael_mobile/app/theme.dart';
import 'package:raphael_mobile/ui/conversation/conversation.dart';
import 'package:raphael_mobile/ui/computer/trackpad.dart';

Future<String> control(String command) async {
  final socket = await Socket.connect(
    Platform.isAndroid ? '10.0.2.2' : '127.0.0.1',
    const int.fromEnvironment('COMPUTER_PORT'),
  );
  try {
    socket.write(command);
    await socket.flush();
    return await utf8.decoder.bind(socket.cast<List<int>>()).join();
  } finally {
    socket.destroy();
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('pair, send, answer, reconnect, deliver and revoke', (
    tester,
  ) async {
    Future<void> waitFor(String label, bool Function() ready) async {
      final end = DateTime.now().add(const Duration(seconds: 45));
      while (!ready()) {
        if (DateTime.now().isAfter(end)) fail('Timed out waiting for $label');
        await tester.pump(const Duration(milliseconds: 120));
      }
    }

    Future<void> tap(Finder finder) async {
      await waitFor(finder.toString(), () => finder.evaluate().isNotEmpty);
      await Scrollable.ensureVisible(
        tester.element(finder.first),
        alignment: .5,
      );
      await tester.pump();
      await waitFor(
        'hit target',
        () => finder.hitTestable().evaluate().isNotEmpty,
      );
      await tester.tap(finder.hitTestable().first);
      await tester.pump();
    }

    Future<void> send(String text) async {
      final field = find.byKey(const Key('input'));
      await tester.enterText(field, text);
      expect(tester.widget<TextField>(field).controller!.text, text);
      await tester.pump();
      await tap(find.byKey(const Key('send')));
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
    }

    tester.testTextInput.register();
    addTearDown(tester.testTextInput.unregister);
    await app.main();
    await tester.pump();
    final paste = find.byKey(const Key('paste'));
    await waitFor(
      'foreground',
      () => tester.binding.lifecycleState == AppLifecycleState.resumed,
    );
    final code = await control(Platform.isAndroid ? 'a' : 'i');
    await Clipboard.setData(ClipboardData(text: code));
    final ready = DateTime.now().add(const Duration(minutes: 1));
    while ((await Clipboard.getData(Clipboard.kTextPlain))?.text != code) {
      if (DateTime.now().isAfter(ready)) fail('Pairing clipboard unavailable');
      await tester.pump(const Duration(milliseconds: 250));
    }
    await tap(paste);
    await tap(find.text('Mira'));
    await waitFor(
      'history',
      () => find
          .descendant(
            of: find.byType(Conversation),
            matching: find.text('Ready.', findRichText: true),
          )
          .evaluate()
          .isNotEmpty,
    );
    await tester.pumpAndSettle();
    final repo = tester
        .element(find.byType(Conversation))
        .read<PhoneRepository>();
    await send('First note');
    await waitFor(
      'delivery',
      () => repo.queue.isEmpty && repo.history.values.first.length == 2,
    );
    await tester.pumpAndSettle();
    await tap(find.text('Friday'));
    await tester.pumpAndSettle();
    await tap(find.byKey(const Key('answer')));
    final allow = find.byWidgetPredicate(
      (widget) =>
          widget is FilledButton &&
          widget.key is ValueKey<String> &&
          widget.enabled,
    );
    await waitFor(
      'armed decision',
      () =>
          allow.evaluate().isNotEmpty &&
          find.byKey(const Key('answer')).evaluate().isEmpty,
    );
    await tap(allow);
    await waitFor(
      'approval',
      () => repo.history.values.first.first.cards.isEmpty,
    );
    final down = decodeObject(await control('d'));
    expect(down['approved'], true);
    expect(down['answered'], true);
    expect(down['sent'], 1);
    await waitFor('offline', () => repo.state == LinkState.offline);
    await send('Second note');
    await waitFor('outbox', () => repo.queue.length == 1);
    expect(repo.history.values.first.first.text, 'Ready.');
    await control('u');
    await waitFor(
      'redelivery',
      () =>
          repo.online &&
          repo.queue.isEmpty &&
          repo.history.values.first.length == 3,
    );
    final words = tester.element(find.byType(Conversation)).words;
    Future<void> back() async {
      await tap(find.byTooltip(words.back));
      await tester.pumpAndSettle();
    }

    await tester.pumpAndSettle();
    await tap(find.byKey(const Key('models')));
    await tap(find.byKey(const ValueKey('effort-low')));
    await tap(find.byKey(const Key('choose-model')));
    await waitFor('model change', () => repo.choices(7)['effort'] == 'low');
    await tester.pumpAndSettle();
    await tap(find.byTooltip(words.desktopOpen));
    await waitFor(
      'live image',
      () => find.byType(RawImage).evaluate().isNotEmpty,
    );
    await tap(find.byTooltip(words.more));
    await tap(find.text(words.takeControl));
    await tap(find.byType(Trackpad));
    await tap(find.text(words.giveBack));
    await waitFor(
      'returned control',
      () => find.byType(Trackpad).evaluate().isEmpty,
    );
    await back();
    await tester.longPress(find.text('Day trip'));
    await tester.pumpAndSettle();
    await tap(find.text('👍'));
    await waitFor(
      'reaction',
      () => repo.history.values.first.first.data
          .object('reactions')
          .list('owner')
          .contains('👍'),
    );
    await back();
    await tap(find.byTooltip(words.settings));
    await tester.pumpAndSettle();
    await tap(find.text('Mira').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('owner-name')), 'Iris');
    await tap(find.byKey(const Key('owner-save')));
    await waitFor(
      'shared owner name',
      () => repo.shared['owner_name'] == 'Iris',
    );
    expect(decodeObject(await control('n'))['owner_name'], 'Iris');
    await waitFor(
      'name from computer',
      () => find.text('Robin').evaluate().isNotEmpty,
    );
    await tap(find.byTooltip(words.close));
    await tester.pumpAndSettle();
    await tap(find.byTooltip(words.tasksTasks));
    await tester.pumpAndSettle();
    await tap(find.byKey(const ValueKey('start-12')));
    await waitFor(
      'started idea',
      () => find.text(words.tasksOpenChat).evaluate().isNotEmpty,
    );
    await tester.pumpAndSettle();
    await back();
    await back();
    await tap(find.byTooltip(words.search));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('search-field')), 'ready');
    await tap(find.text(words.messages));
    await tester.pumpAndSettle();
    await waitFor(
      'focused hit',
      () => find.text('Day trip').evaluate().isNotEmpty,
    );
    await tap(find.text('Mira'));
    await tester.pumpAndSettle();
    await tap(find.text('First ferry'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('routine-title')),
      'Morning ferry',
    );
    await tap(find.byKey(const Key('save-routine')));
    await waitFor(
      'changed routine',
      () =>
          find.text('Morning ferry').evaluate().isNotEmpty &&
          find.byKey(const Key('save-routine')).evaluate().isEmpty,
    );
    await back();
    await back();
    await tap(find.text('Ferry & rail'));
    await tester.pumpAndSettle();
    await send('Group note');
    await waitFor(
      'group message',
      () => repo.queue.isEmpty && find.text('Group note').evaluate().isNotEmpty,
    );
    await back();
    await tap(find.byTooltip(words.add));
    await tap(find.text(words.newMember));
    await tester.pumpAndSettle();
    await tap(find.byKey(const Key('create-member')));
    await waitFor(
      'created member',
      () => repo.viewing?.member == 9 && repo.member(9) != null,
    );
    final result = decodeObject(await control('x'));
    expect(result['sent'], 2);
    expect(result['group'], 'Group note');
    expect(result['title'], 'Morning ferry');
    for (final key in [
      'member',
      'reaction',
      'searched',
      'located',
      'started',
      'model',
      'watched',
      'returned',
    ]) {
      expect(result[key], true, reason: key);
    }
    await waitFor('removal', () => paste.evaluate().isNotEmpty);
    expect(repo.history, isEmpty);
    expect(repo.paired, isFalse);
    expect(repo.problem, isNull);
  });
}
