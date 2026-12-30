import 'package:flutter/material.dart';

import '../../app/lucide.dart';
import '../../app/theme.dart';
import '../core/block.dart';
import 'emoji_grid.dart';

class MessageMenu extends StatefulWidget {
  const MessageMenu({
    required this.selected,
    required this.canReact,
    required this.canThread,
    this.canReply = true,
    this.canAsk = false,
    required this.canUnread,
    super.key,
  });
  final List<Object?> selected;
  final bool canReact, canThread, canUnread, canAsk, canReply;
  @override
  State<MessageMenu> createState() => _MessageMenuState();
}

class _MessageMenuState extends State<MessageMenu> {
  bool expanded = false;

  @override
  Widget build(BuildContext context) {
    final w = context.words;
    if (expanded) return EmojiGrid(() => setState(() => expanded = false));
    Widget action(String value, String label, IconData icon) => ListTile(
      leading: Icon(icon, color: context.colors.onSurface),
      title: Text(label),
      onTap: () => Navigator.pop(context, value),
    );
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(14, 6, 14, 18),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 34,
              height: 5,
              decoration: ShapeDecoration(
                color: context.colors.outline,
                shape: pill,
              ),
            ),
            if (widget.canReact) ...[
              const SizedBox(height: 18),
              Semantics(
                label: w.reactions,
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final emoji in const [
                      '👍',
                      '👎',
                      '❤️',
                      '😂',
                      '🎉',
                      '😮',
                    ])
                      Semantics(
                        selected: widget.selected.contains(emoji),
                        child: Material(
                          color: widget.selected.contains(emoji)
                              ? context.colors.surfaceContainerHigh
                              : context.colors.surfaceContainer,
                          shape: pill,
                          child: InkWell(
                            customBorder: pill,
                            onTap: () => Navigator.pop(context, emoji),
                            child: SizedBox.square(
                              dimension: 44,
                              child: Center(
                                child: Text(
                                  emoji,
                                  style: const TextStyle(fontSize: emojiSize),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    Material(
                      color: context.colors.surfaceContainer,
                      shape: pill,
                      child: IconButton(
                        tooltip: w.emojiMore,
                        icon: const Icon(Lucide.react),
                        onPressed: () => setState(() => expanded = true),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            if (widget.canReply)
              Block([
                action('reply', w.reply, Lucide.reply),
                if (widget.canAsk) action('side', w.askSide, Lucide.side),
                if (widget.canThread)
                  action('thread', w.threadReply, Lucide.side),
                if (widget.canUnread)
                  action('unread', w.markUnread, Lucide.unread),
              ]),
            const SizedBox(height: 12),
            Block([action('copy', w.copy, Lucide.copy)]),
          ],
        ),
      ),
    );
  }
}
