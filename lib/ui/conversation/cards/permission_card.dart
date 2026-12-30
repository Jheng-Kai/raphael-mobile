import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/labels.dart';
import '../../../app/lucide.dart';
import '../../../app/approval.dart';
import '../../../app/theme.dart';
import '../../../data/models/wire.dart';
import '../conversation_model.dart';
import 'decision.dart';

class PermissionCard extends StatefulWidget {
  const PermissionCard(this.card, {this.actor, super.key});
  final String? actor;
  final Json card;
  @override
  State<PermissionCard> createState() => _PermissionCardState();
}

class _PermissionCardState extends State<PermissionCard> {
  bool open = false, more = false;
  @override
  Widget build(BuildContext context) {
    final c = widget.card, w = context.words;
    final m = context.watch<ConversationModel>();
    final f = c.object('facts');
    final a = Approval(w, widget.actor ?? w.nameOf(m.member), f);
    final pending = c['state'] == 'pending';
    final task =
        c['task_id'] ??
        m.repo.waiting
            .where(
              (r) =>
                  r['id'] == c['id'] &&
                  r.object('permission')['digest'] == c['digest'],
            )
            .firstOrNull?['task_id'];
    final available =
        c.str('digest').isNotEmpty && (c['source'] == 'ask' || task is int);
    final status = switch (c['state']) {
      'allowed' || 'always' => w.allowed,
      'denied' => w.cardsDenied,
      'expired' => w.expired,
      _ => w.approvalNeeded,
    };
    final command = f.str('command');
    final large = MediaQuery.textScalerOf(context).scale(15) > 20;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: pending ? null : () => setState(() => open = !open),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: pending ? 0 : 44),
            child: Row(
              children: [
                const Icon(Lucide.shield, size: 18),
                const SizedBox(width: gap),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      style: context.type.bodySmall,
                      children: [
                        if (pending || !large)
                          TextSpan(
                            text: '${a.area}  ',
                            style: context.type.titleSmall,
                          ),
                        TextSpan(
                          text: pending ? status : '$status · ${a.action}',
                        ),
                      ],
                    ),
                    maxLines: pending ? 2 : 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (!pending) Icon(open ? Lucide.up : Lucide.down),
              ],
            ),
          ),
        ),
        if (pending || open) ...[
          const SizedBox(height: gap),
          Text(a.title, style: context.type.titleMedium),
          if (a.place.isNotEmpty)
            SelectableText(a.place, style: context.type.bodySmall),
          if (command.isNotEmpty ||
              f.rows('fields').isNotEmpty ||
              f.rows('more').isNotEmpty)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: gap),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: context.inset,
                borderRadius: quoteRadius,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (command.isNotEmpty)
                    SelectableText(
                      command,
                      style: const TextStyle(fontFamily: 'monospace'),
                    ),
                  for (final row in [
                    ...f.rows('fields'),
                    if (more) ...f.rows('more'),
                  ]) ...[
                    if (a.label(row).isNotEmpty)
                      Text(a.label(row), style: context.type.bodySmall),
                    SelectableText(a.value(row)),
                    const SizedBox(height: gap),
                  ],
                  if (f.rows('more').isNotEmpty)
                    TextButton.icon(
                      onPressed: () => setState(() => more = !more),
                      style: TextButton.styleFrom(padding: EdgeInsets.zero),
                      label: Text(more ? w.showLess : w.cardsShow),
                      icon: Icon(more ? Lucide.up : Lucide.down),
                    ),
                ],
              ),
            ),
          for (final warning in f.list('warnings').whereType<String>())
            Padding(
              padding: const EdgeInsets.only(top: gap),
              child: Row(
                children: [
                  const Icon(Lucide.warning),
                  const SizedBox(width: gap),
                  Expanded(child: Text(a.warning(warning))),
                ],
              ),
            ),
          if (pending) ...[
            const SizedBox(height: gutter),
            if (available)
              Decision({...c, 'task_id': ?task})
            else
              Text(w.openOnComputer, style: context.type.bodySmall),
          ],
        ],
      ],
    );
  }
}
