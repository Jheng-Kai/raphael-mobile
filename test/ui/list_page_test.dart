import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raphael_mobile/app/theme.dart';
import 'package:raphael_mobile/l10n/app_localizations.dart';
import 'package:raphael_mobile/ui/core/float_button.dart';
import 'package:raphael_mobile/ui/core/list_page.dart';
import 'package:raphael_mobile/ui/core/sheet_bar.dart';

void main() {
  testWidgets('a page scrolls under its bar and to the edge of the screen', (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(393, 852)
      ..padding = const FakeViewPadding(top: 59, bottom: 34);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: phoneTheme(Brightness.light),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => ListPage(
            bar: sheetBar(context, 'Rows', back: true),
            padding: EdgeInsets.zero,
            children: [
              for (var i = 0; i < 40; i++)
                ListTile(title: Text('$i'), subtitle: const Text('second')),
            ],
          ),
        ),
      ),
    );
    final list = find.byType(SingleChildScrollView);
    expect(tester.getTopLeft(find.byType(FloatButton)).dy, 65);
    expect(tester.getRect(list), const Rect.fromLTWH(0, 0, 393, 852));
    expect(tester.getTopLeft(find.byType(ListTile).first).dy, 115);
    await tester.drag(list, const Offset(0, -9000));
    await tester.pumpAndSettle();
    expect(tester.getBottomLeft(find.byType(ListTile).last).dy, 818);
    final second = tester.renderObject<RenderParagraph>(
      find.text('second').last,
    );
    final type = phoneTheme(Brightness.light).textTheme.bodySmall!;
    expect(second.text.style!.color, type.color);
    expect(second.text.style!.fontFamily, type.fontFamily);
  });
}
