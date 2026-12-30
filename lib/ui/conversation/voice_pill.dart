import 'package:flutter/material.dart';

import '../../app/lucide.dart';
import '../../app/theme.dart';
import '../core/wait.dart';
import 'conversation_model.dart';

class VoicePill extends StatelessWidget {
  const VoicePill(this.model, {super.key});
  final ConversationModel model;
  @override
  Widget build(BuildContext context) {
    final w = context.words;
    final time =
        '${model.seconds ~/ 60}:${(model.seconds % 60).toString().padLeft(2, '0')}';
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        IconButton(
          tooltip: w.cancel,
          onPressed: model.cancelVoice,
          icon: const Icon(Lucide.close),
        ),
        if (model.recording) ...[
          Flexible(
            child: TextButton.icon(
              onPressed: model.finishVoice,
              icon: Icon(Icons.stop_rounded, semanticLabel: w.stop),
              label: Text(time),
              style: TextButton.styleFrom(
                foregroundColor: recordingColor,
                backgroundColor: recordingColor.withValues(alpha: .10),
              ),
            ),
          ),
          IconButton.filled(
            style: IconButton.styleFrom(
              foregroundColor: context.colors.surface,
              backgroundColor: context.colors.onSurface,
            ),
            tooltip: w.endVoice,
            icon: const Icon(Lucide.arrowUp),
            onPressed: model.finishVoice,
          ),
        ] else
          const SizedBox.square(dimension: 44, child: Wait()),
      ],
    );
  }
}
