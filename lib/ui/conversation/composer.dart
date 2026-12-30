import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../app/labels.dart';
import '../../app/lucide.dart';
import '../../app/theme.dart';
import '../../data/models/wire.dart';
import '../../data/repositories/phone_repository.dart';
import '../core/float_button.dart';
import '../core/sheet_bar.dart';
import '../models/model_picker.dart';
import 'conversation_model.dart';
import 'mentions.dart';
import 'voice_pill.dart';
import 'send_button.dart';

class Composer extends StatelessWidget {
  const Composer(this.model, {super.key});
  final ConversationModel model;

  Future<void> _pick(BuildContext context) async {
    final w = context.words;
    final box = context.findRenderObject()! as RenderBox;
    final position = box.localToGlobal(Offset.zero);
    final view = Overlay.of(context).context.findRenderObject()! as RenderBox;
    final entries = [
      (1, Lucide.photo, w.photos),
      (2, Lucide.camera, w.camera),
      (3, Lucide.attach, w.attach),
    ];
    const width = 250.0, padding = 26.0, iconSize = 21.0, spacing = 14.0;
    var height = 30.0;
    for (final entry in entries) {
      final painter = TextPainter(
        text: TextSpan(text: entry.$3, style: context.type.bodyMedium),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout(maxWidth: width - 2 * padding - iconSize - spacing);
      height += painter.height < 44 ? 44 : painter.height.ceilToDouble();
      painter.dispose();
    }
    final choice = await showMenu<int>(
      context: context,
      constraints: const BoxConstraints.tightFor(width: width),
      position: RelativeRect.fromRect(
        Rect.fromLTWH(8, position.dy - height, width, 0),
        Offset.zero & view.size,
      ),
      elevation: 10,
      items: [
        for (final (i, icon, title) in entries)
          PopupMenuItem(
            value: i,
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: padding),
            child: Row(
              children: [
                Icon(icon, size: iconSize),
                const SizedBox(width: spacing),
                Expanded(child: Text(title, style: context.type.bodyMedium)),
              ],
            ),
          ),
      ],
    );
    if (choice != null) {
      await model.attach(switch (choice) {
        1 => ImageSource.gallery,
        2 => ImageSource.camera,
        _ => null,
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = model, w = context.words;
    return Padding(
      padding: const EdgeInsets.fromLTRB(30, 8, 30, 0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Mentions(m),
          if (m.problem != null || m.failed)
            Text(switch (m.problem) {
              'models.001' => w.noModel,
              'permission' => w.micBlocked,
              'empty' => w.emptyFile,
              'oversized' => w.tooLarge,
              _ => w.runError,
            }, style: context.type.bodySmall),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Builder(
                builder: (context) => FloatButton(
                  w.add,
                  const Icon(Lucide.add, size: 26),
                  () => _pick(context),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: fieldRadius,
                    color: context.colors.surfaceContainerLowest,
                    boxShadow: shadow,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (m.quote.isNotEmpty)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(start: 16),
                          child: Row(
                            children: [
                              const Icon(Lucide.reply),
                              const SizedBox(width: gap),
                              Expanded(
                                child: Text(
                                  m.quote.str('text'),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.type.bodySmall,
                                ),
                              ),
                              IconButton(
                                tooltip: w.close,
                                onPressed: () => m.reply({}),
                                icon: const Icon(Lucide.close),
                              ),
                            ],
                          ),
                        ),
                      if (m.attachments.isNotEmpty)
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (final file in m.attachments)
                                InputChip(
                                  label: Text(file.str('name')),
                                  onDeleted: () => m.remove(file),
                                ),
                            ],
                          ),
                        ),
                      if (m.voiceActive)
                        VoicePill(m)
                      else
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const SizedBox(width: gutter),
                            Expanded(
                              child: TextField(
                                key: const Key('input'),
                                controller: m.input,
                                minLines: 1,
                                maxLines: 4,
                                style: context.type.bodyMedium,
                                decoration: InputDecoration(
                                  hintText: m.repo.isTask(m.thread)
                                      ? w.tasksReplyTask
                                      : m.inThread
                                      ? w.threadReply
                                      : m.thread.group
                                      ? w.groupMessage
                                      : w.ask(w.nameOf(m.member)),
                                  hintStyle: context.type.bodyMedium?.copyWith(
                                    color: context.colors.outline,
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    vertical: 11,
                                  ),
                                  isDense: true,
                                ),
                              ),
                            ),
                            if (!m.thread.group &&
                                !m.ready &&
                                !m.inThread &&
                                !m.repo.isTask(m.thread))
                              IconButton(
                                key: const Key('models'),
                                tooltip: w.chooseTitle,
                                onPressed: () => showPanel<void>(
                                  context,
                                  ModelPicker(m.member.id),
                                ),
                                icon: const Icon(Lucide.sparkles, size: 20),
                              ),
                            if (m.ready)
                              SendButton(m.saving ? null : m.send)
                            else if (m.working)
                              IconButton(
                                tooltip: w.stop,
                                onPressed:
                                    m.repo.online &&
                                        (m.active != null || m.thread.group)
                                    ? m.stop
                                    : null,
                                icon: const Icon(Icons.stop_circle_rounded),
                              )
                            else
                              IconButton(
                                key: const Key('dictate'),
                                tooltip: m.repo.online ? w.dictate : w.offline,
                                onPressed: m.repo.online ? m.dictate : null,
                                icon: Container(
                                  width: 34,
                                  height: 30,
                                  decoration: ShapeDecoration(
                                    shape: pill,
                                    color: context.colors.surfaceContainer,
                                  ),
                                  child: Icon(
                                    Lucide.mic,
                                    size: 18,
                                    color: context.colors.onSurfaceVariant,
                                  ),
                                ),
                                padding: EdgeInsets.zero,
                              ),
                            const SizedBox(width: 6),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
