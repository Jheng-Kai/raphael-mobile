import 'package:flutter/material.dart';

import '../../app/theme.dart';

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(gutter, 0, gutter, gap),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: context.type.bodySmall?.copyWith(color: context.colors.outline),
      ),
    ),
  );
}
