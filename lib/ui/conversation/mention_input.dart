import 'package:flutter/material.dart';

import '../../app/theme.dart';

class MentionInput extends TextEditingController {
  Iterable<String> names = const [];
  static final trigger = RegExp(
    r'(?<![\p{L}\p{N}_])[@＠]([^@＠\n]*)$',
    unicode: true,
  );
  RegExpMatch? get match {
    if (!selection.isValid ||
        !selection.isCollapsed ||
        !value.composing.isCollapsed) {
      return null;
    }
    return trigger.firstMatch(text.substring(0, selection.extentOffset));
  }

  void insert(String name) {
    final at = match;
    if (at == null) return;
    final tag = text.startsWith(' ', at.end) ? '@$name' : '@$name ';
    value = TextEditingValue(
      text: text.replaceRange(at.start, at.end, tag),
      selection: TextSelection.collapsed(offset: at.start + tag.length),
    );
  }

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    if (withComposing && !value.composing.isCollapsed ||
        !text.contains(RegExp('[@＠]')) ||
        names.isEmpty) {
      return super.buildTextSpan(
        context: context,
        style: style,
        withComposing: withComposing,
      );
    }
    final targets = names.where((s) => s.isNotEmpty).map(RegExp.escape).toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    final pattern = RegExp(
      r'(?<![\p{L}\p{N}_])[@＠](?:' + targets.join('|') + r')(?![\p{L}\p{N}_])',
      caseSensitive: false,
      unicode: true,
    );
    final spans = <TextSpan>[];
    var start = 0;
    for (final hit in pattern.allMatches(text)) {
      spans.add(TextSpan(text: text.substring(start, hit.start)));
      spans.add(
        TextSpan(
          text: hit[0],
          style: const TextStyle(color: mentionColor),
        ),
      );
      start = hit.end;
    }
    spans.add(TextSpan(text: text.substring(start)));
    return TextSpan(style: style, children: spans);
  }
}
