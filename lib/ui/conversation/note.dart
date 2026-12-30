import 'package:flutter/material.dart';

import '../../app/theme.dart';

class Note extends StatelessWidget {
  const Note(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: gap),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: context.type.bodySmall?.copyWith(
          fontSize: timeSize,
          color: context.colors.outline,
        ),
      ),
    ),
  );
}
