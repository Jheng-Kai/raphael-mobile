import 'package:flutter/material.dart';

import '../../app/lucide.dart';
import '../../app/theme.dart';

class SendButton extends StatelessWidget {
  const SendButton(this.send, {super.key});
  final VoidCallback? send;
  @override
  Widget build(BuildContext context) => IconButton.filled(
    key: const Key('send'),
    tooltip: context.words.send,
    style: IconButton.styleFrom(
      backgroundColor: context.colors.onSurface,
      foregroundColor: context.colors.surface,
      minimumSize: const Size(36, 30),
      padding: EdgeInsets.zero,
    ),
    onPressed: send,
    icon: const Icon(Lucide.arrowUp, size: 20),
  );
}
