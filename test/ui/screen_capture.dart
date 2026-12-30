import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const output = String.fromEnvironment('PICTURES');

Future<void> loadPreviewAssets() async {
  final bytes = await rootBundle.load('NOTICES.Z');
  final notices = utf8.decode(gzip.decode(Uint8List.sublistView(bytes)));
  LicenseRegistry.addLicense(() async* {
    for (final notice in notices.split('\n${'-' * 80}\n')) {
      final split = notice.indexOf('\n\n');
      if (split < 0) continue;
      yield LicenseEntryWithLineBreaks(
        notice.substring(0, split).split('\n'),
        notice.substring(split + 2),
      );
    }
  });

  final root = Platform.environment['FLUTTER_ROOT'];
  if (root == null) return;
  final kit = '$root/bin/cache/artifacts/material_fonts';
  final system = Platform.environment['SystemRoot'];
  final paths = {
    'Roboto': [
      for (final weight in ['Regular', 'Medium', 'Bold'])
        '$kit/Roboto-$weight.ttf',
    ],
    'Lucide': ['fonts/lucide.ttf'],
    'MaterialIcons': ['$kit/MaterialIcons-Regular.otf'],
    'monospace': [
      '$system/Fonts/consola.ttf',
      '/System/Library/Fonts/Menlo.ttc',
      '$kit/Roboto-Regular.ttf',
    ],
    'CJK': [
      '$system/Fonts/NotoSansTC-VF.ttf',
      '/System/Library/Fonts/PingFang.ttc',
      '/System/Library/Fonts/LanguageSupport/PingFang.ttc',
    ],
    'Simplified': ['$system/Fonts/msyh.ttc'],
    'Hangul': [
      '$system/Fonts/malgun.ttf',
      '/System/Library/Fonts/AppleSDGothicNeo.ttc',
    ],
    'Emoji': [
      '$system/Fonts/seguiemj.ttf',
      '/System/Library/Fonts/Apple Color Emoji.ttc',
    ],
    'Thai': ['$system/Fonts/tahoma.ttf', '/System/Library/Fonts/Thonburi.ttc'],
  };
  for (final entry in paths.entries) {
    final loader = FontLoader(entry.key);
    for (final path in entry.value) {
      final file = File(path);
      if (!path.startsWith(kit) && !file.existsSync()) continue;
      loader.addFont(
        Future.value(ByteData.sublistView(file.readAsBytesSync())),
      );
      if (entry.key != 'Roboto') break;
    }
    await loader.load();
  }
}

Future<void> capture(
  WidgetTester tester,
  GlobalKey key,
  String language,
  String name,
) async {
  if (output.isEmpty) return;
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 3);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final folder = Directory('$output/$language')..createSync(recursive: true);
    File('${folder.path}/$name.png')
        .writeAsBytesSync(bytes!.buffer.asUint8List());
    image.dispose();
  });
}
