import 'package:flutter/material.dart';

import '../../app/labels.dart';
import '../../app/theme.dart';
import '../../data/models/wire.dart';
import '../core/face.dart';
import '../core/matched.dart';
import '../core/time.dart';

class MemberRow extends StatelessWidget {
  const MemberRow(
    this.member,
    this.open, {
    super.key,
    this.preview,
    this.title,
    this.kind,
    this.query = '',
    this.waiting = false,
  });
  final Member member;
  final VoidCallback open;
  final String? preview, kind, title;
  final String query;
  final bool waiting;

  Widget _line(String value, TextStyle? style) => Text.rich(
    matched(value, query, before: preview == null ? null : 10),
    style: style,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
  );

  @override
  Widget build(BuildContext context) {
    final m = member;
    final time = kind ?? (m.time == 0 ? '' : messageTime(context, m.time));
    final detail = kind != null
        ? preview
        : waiting
        ? context.words.membersWaitingShort
        : m.busy
        ? context.words.describe(m.data, step: true)
        : m.preview;
    final scale = MediaQuery.textScalerOf(context);
    final height = scale.scale(17) * 1.3 + scale.scale(15) * 1.25 + 32;
    return InkWell(
      onTap: open,
      child: Container(
        constraints: BoxConstraints(minHeight: height < 80 ? 80 : height),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          children: [
            Face(m, size: 52, moving: m.busy),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Flexible(
                              child: _line(
                                title ?? context.words.nameOf(m),
                                context.type.titleMedium,
                              ),
                            ),
                            if (m.title.isNotEmpty && kind == null) ...[
                              const SizedBox(width: gap),
                              Flexible(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: context.colors.surfaceContainer,
                                    borderRadius: tagRadius,
                                  ),
                                  child: _line(
                                    m.title,
                                    context.type.bodySmall?.copyWith(
                                      fontSize: timeSize,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (time.isNotEmpty) ...[
                        const SizedBox(width: gap),
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.sizeOf(context).width * .3,
                          ),
                          child: Text(
                            time,
                            style: context.type.bodySmall?.copyWith(
                              fontSize: timeSize,
                              color: context.colors.outline,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (detail != null) ...[
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Expanded(child: _line(detail, context.type.bodySmall)),
                        if (m.unread && kind == null)
                          Semantics(
                            label: context.words.unread,
                            child: Icon(Icons.circle, color: m.fill, size: 9),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
