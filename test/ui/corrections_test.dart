import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raphael_mobile/app/theme.dart';
import 'package:raphael_mobile/ui/core/sheet_bar.dart';
import 'package:raphael_mobile/data/models/wire.dart';
import 'package:raphael_mobile/data/repositories/phone_repository.dart';
import 'package:raphael_mobile/ui/members/routine_editor.dart';

import '../fake_link.dart';
import 'phone_app.dart';

void main() {
  Future<BuildContext> mount(WidgetTester tester) async {
    final repo =
        PhoneRepository(
            FakeLink()
              ..intercept = (_, _) async => throw const LinkError('invalid'),
            MemoryCache(),
          )
          ..state = LinkState.connected
          ..timeZone = 'UTC'
          ..paired = true;
    addTearDown(repo.dispose);
    await tester.pumpWidget(
      phoneApp(
        repo,
        platform: TargetPlatform.iOS,
        RoutineEditor(
          Member({'id': 7}),
          routine: fixture('routines.list')
              .object('result')
              .rows('routines')
              .single,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return tester.element(find.byType(RoutineEditor));
  }

  testWidgets(
    'iPhone schedules use a menu and a time wheel without duplicate labels',
    (tester) async {
      final context = await mount(tester);
      expect(find.textContaining(context.words.daily), findsOneWidget);
      expect(find.text('06:15'), findsOneWidget);
      expect(find.byType(DropdownButton<String>), findsNothing);
      await tester.tap(find.text(context.words.daily));
      await tester.pumpAndSettle();
      await tester.tap(find.text(context.words.weekdays).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text(context.words.timeOfDay));
      await tester.pumpAndSettle();
      expect(find.byType(CupertinoDatePicker), findsOneWidget);
    },
  );
  testWidgets(
    'a failed routine save keeps the edit and reports the failed action',
    (tester) async {
      final context = await mount(tester);
      await tester.tap(find.byKey(const Key('save-routine')));
      await tester.pumpAndSettle();
      expect(find.text(context.words.reasonUnknown), findsNothing);
      expect(find.text(context.words.saveFailed), findsOneWidget);
    },
  );
  testWidgets('a dark panel is raised above the page without a border', (
    tester,
  ) async {
    final page = await mount(tester);
    final sheet = GlobalKey();
    final result = showPanel<void>(page, Scaffold(key: sheet));
    await tester.pumpAndSettle();
    final top = Theme.of(sheet.currentContext!);
    expect(top.scaffoldBackgroundColor, page.colors.surfaceContainer);
    expect(
      top.scaffoldBackgroundColor,
      isNot(Theme.of(page).scaffoldBackgroundColor),
    );
    expect(top.appBarTheme.backgroundColor, top.scaffoldBackgroundColor);
    Navigator.pop(sheet.currentContext!);
    await tester.pumpAndSettle();
    await result;
  });
}
