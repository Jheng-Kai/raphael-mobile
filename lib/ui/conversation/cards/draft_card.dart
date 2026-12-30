import 'package:flutter/material.dart';

import '../../../app/lucide.dart';
import '../../../app/theme.dart';
import '../../../data/models/wire.dart';
import 'decision.dart';

class DraftCard extends StatelessWidget {
  const DraftCard(this.card, {super.key});
  final Json card;
  @override
  Widget build(BuildContext context) {
    final w = context.words;
    final email = card['kind'] == 'email';
    final from = card.object('from').str('name');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(email ? Lucide.mail : Lucide.chat),
            const SizedBox(width: gap),
            Expanded(
              child: Text(
                email ? w.mailTitle : w.slackTitle,
                style: context.type.titleMedium,
              ),
            ),
          ],
        ),
        const SizedBox(height: gutter),
        if (card.str('subject').isNotEmpty)
          Text(card.str('subject'), style: context.type.titleMedium),
        if (from.isNotEmpty) ...[
          const SizedBox(height: gap),
          Row(
            children: [
              Text(w.from, style: context.type.bodySmall),
              const SizedBox(width: gap),
              Expanded(child: Text(from)),
            ],
          ),
          const Divider(height: 20),
        ],
        for (final key in ['to', 'cc'])
          if (card[key] != null && card[key] != '')
            Column(
              children: [
                if (key != 'to') const Divider(height: 20),
                Row(
                  children: [
                    Text(
                      key == "to" ? w.to : w.cc,
                      style: context.type.bodySmall,
                    ),
                    const SizedBox(width: gap),
                    Expanded(child: Text(card[key].toString())),
                  ],
                ),
              ],
            ),
        const Divider(height: 24),
        SelectableText(card.str('body')),
        const SizedBox(height: gutter),
        Decision(card),
      ],
    );
  }
}
