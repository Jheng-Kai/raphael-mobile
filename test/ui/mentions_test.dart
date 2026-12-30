import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raphael_mobile/ui/conversation/mention_input.dart';

void main() {
  test(
    'mentions replace only the active name and leave email addresses alone',
    () {
      final field = MentionInput()..text = 'a@b';
      field.selection = const TextSelection.collapsed(offset: 3);
      expect(field.match, isNull);
      field.text = 'Hi ＠Mi now';
      field.selection = const TextSelection.collapsed(offset: 6);
      field.insert('Mira');
      expect(field.text, 'Hi @Mira now');
      expect(field.selection.baseOffset, 8);
      field.dispose();
    },
  );
}
