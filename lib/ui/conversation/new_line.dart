import 'package:flutter/material.dart';

import '../../app/theme.dart';

class NewLine extends StatelessWidget {
  const NewLine({super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 18),
    child: Row(
      children: [
        const Expanded(child: Divider(color: mentionColor)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Text(
            context.words.newLine.toUpperCase(),
            style: context.type.bodySmall?.copyWith(color: mentionColor),
          ),
        ),
        const Expanded(child: Divider(color: mentionColor)),
      ],
    ),
  );
}
