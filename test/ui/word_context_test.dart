import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:raphael_mobile/data/models/wire.dart';

void main() {
  test('routine time and failures use context appropriate words', () {
    final keys = decodeObject(File('tool/words.json').readAsStringSync());
    expect(keys['timeOfDay'], 'auto.when');
    expect(keys['runError'], isNot('agent.reason.error'));
    expect(keys['participants'], 'rooms.members');
    for (final (locale, time) in [
      ('zh_TW', '時間'),
      ('zh_CN', '时间'),
      ('ja', '実行日時'),
      ('de', 'Wann'),
    ]) {
      final labels = decodeObject(
        File('lib/l10n/app_$locale.arb').readAsStringSync(),
      );
      expect(labels['timeOfDay'], time);
      expect(labels['saveFailed'], isNot(labels['reasonUnknown']));
    }
  });
}
