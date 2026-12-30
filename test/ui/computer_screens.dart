import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:raphael_mobile/data/models/wire.dart';
import 'package:raphael_mobile/data/repositories/phone_repository.dart';
import 'package:raphael_mobile/l10n/app_localizations.dart';
import 'package:raphael_mobile/ui/computer/computer_model.dart';
import 'package:raphael_mobile/ui/computer/computer_page.dart';
import 'package:raphael_mobile/ui/computer/live_picture.dart';
import 'package:raphael_mobile/ui/computer/trackpad.dart';

import 'preview.dart';

Future<ui.Image> sampleWindow(Json data) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final paint = Paint();
  void rect(double x, double y, double w, double h, int color, [double r = 0]) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)),
      paint..color = Color(color),
    );
  }

  void line(
    String value,
    double x,
    double y,
    double size,
    int color, {
    bool bold = false,
  }) {
    final p = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: value,
        style: TextStyle(
          fontFamily: 'Roboto',
          fontFamilyFallback: const ['CJK'],
          color: Color(color),
          fontSize: size,
          fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
        ),
      ),
    )..layout(maxWidth: 850);
    p.paint(canvas, Offset(x, y));
    p.dispose();
  }

  canvas.drawRect(
    const Rect.fromLTWH(0, 0, 1280, 800),
    Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xff264353), Color(0xff10131c)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(const Rect.fromLTWH(0, 0, 1280, 800)),
  );
  rect(86, 64, 1108, 672, 0xfffafafa, 23);
  rect(86, 64, 1108, 64, 0xffe3e8ed, 23);
  rect(86, 95, 1108, 35, 0xffe3e8ed);
  for (var i = 0; i < 3; i++) {
    rect(114 + i * 31.0, 88, 16, 16, 0xff8293a5, 8);
  }
  rect(268, 81, 826, 32, 0xfffafafa, 14);
  line(data.str('routine'), 158, 182, 45, 0xff152333, bold: true);
  line(data.str('plan'), 158, 264, 29, 0xff526174);
  for (var i = 0; i < 4; i++) {
    rect(158, 341 + 83.0 * i, 958, 1, 0xffd3d6dd);
    line('A ${i + 1}', 164, 362 + 83.0 * i, 29, 0xff325273, bold: true);
    line(
      ['08:30', '11:45', '15:10', '17:45'][i],
      448,
      362 + 83.0 * i,
      30,
      0xff132c40,
    );
    line(
      ['09:05', '12:20', '15:45', '18:20'][i],
      858,
      362 + 83.0 * i,
      30,
      0xff132c40,
    );
  }
  final picture = recorder.endRecording();
  try {
    return await picture.toImage(1280, 800);
  } finally {
    picture.dispose();
  }
}

Future<void> computerScreens(
  WidgetTester tester,
  Preview repo,
  AppLocalizations w,
  Future<void> Function(String, Widget) show,
  Future<void> Function(String) shot,
  Future<void> Function(Finder) tap,
) async {
  final member = repo.member;
  await show('watch-connecting', ComputerPage(member, member.thread));
  final model = tester.element(find.byType(LivePicture)).read<ComputerModel>();
  model.image = await tester.runAsync(() => sampleWindow(repo.data));
  model.pointer = const Offset(753, 430);
  model.refresh();
  await shot('watch');
  expect(find.byType(RawImage), findsOneWidget);
  await tap(find.byTooltip(w.more));
  await shot('watch-menu');
  await tap(find.text(w.takeControl));
  await shot('control');
  expect(find.byType(Trackpad), findsOneWidget);
  await tester.tapAt(const Offset(184, 304));
  await tester.pump();
  expect(
    repo.link.calls.any(
      (c) => c.$1 == 'viewer.input' && c.$2['kind'] == 'click',
    ),
    isTrue,
  );
  await tap(find.byTooltip(w.more));
  await shot('control-menu');
  await tap(find.text(w.recenter));
  final point = tester.getCenter(find.byType(Trackpad));
  await tester.longPressAt(point);
  final first = await tester.startGesture(point);
  final other = await tester.startGesture(
    point + const Offset(50, 0),
    pointer: 55,
  );
  await other.moveBy(const Offset(0, -60));
  await other.up();
  await first.up();
  await tester.tapAt(point);
  await tester.dragFrom(point, const Offset(80, 0));
  await tester.pump();
  final pointer = repo.link.calls
      .where((call) => call.$1 == 'viewer.input')
      .map((call) => call.$2);
  expect(pointer.any((p) => p['button'] == 'right'), isTrue);
  expect(
    pointer.map((p) => p['kind']),
    containsAllInOrder(['scroll', 'down', 'move', 'up']),
  );
  await tap(find.byTooltip(w.keyboard));
  await shot('keyboard');
  expect(find.text('Ctrl'), findsOneWidget);
  await tap(find.text('Ctrl'));
  await tap(find.byTooltip('→'));
  final events = repo.link.calls.where(
    (c) => c.$1 == 'viewer.input' && c.$2['kind'] == 'key',
  );
  expect(events.map((e) => e.$2['pressed']), [true, true, false, false]);
  model.type('A\u0007B\n', paste: true);
  await tester.pump();
  expect(repo.link.calls.last.$2['text'], 'AB\n');
  repo.visibility(false);
  await tester.pump();
  expect(model.closed, isTrue);
  expect(model.image!.debugDisposed, isFalse);
  expect(repo.link.calls.last.$1, 'viewer.close');
  repo.visibility(true);
  repo.link.unavailable = true;
  await show('watch-lost', ComputerPage(member, member.thread));
  expect(find.text(w.desktopLost), findsOneWidget);
  repo.link.unavailable = false;
  await tester.pump(const Duration(seconds: 2));
  expect(repo.link.calls.last.$1, 'viewer.open');
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
}
