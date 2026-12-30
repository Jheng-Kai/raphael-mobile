import 'package:flutter/material.dart';

import '../../app/labels.dart';
import '../../app/theme.dart';
import '../../data/models/wire.dart';
import '../core/time.dart';
import '../tasks/task_link.dart';
import 'message.dart';
import 'new_line.dart';
import 'note.dart';
import 'cards/card_view.dart';

class TurnView extends StatelessWidget {
  const TurnView(
    this.turn, {
    super.key,
    required this.time,
    this.unread = false,
  });
  final Turn turn;
  final bool time, unread;

  @override
  Widget build(BuildContext context) {
    final t = turn, d = t.data;
    final messages = t.messages;
    final approvals = [...d.rows('permissions')];
    Iterable<Widget> through(int seq) sync* {
      for (final p in approvals.toList()) {
        if (p.number('after_seq') <= seq) {
          approvals.remove(p);
          yield CardView(p, key: ValueKey(p['id']));
        }
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (time) Note(messageTime(context, t.created, thread: true)),
        if (t.question.isNotEmpty)
          Message(
            t.question,
            mine: true,
            quote: d.object('quote'),
            turn: t,
            messageKey: 'owner',
          ),
        for (final file in d.rows('attachments'))
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: CardView(file),
          ),
        if (unread) const NewLine(),
        for (final message in messages) ...[
          ...through(message.number('seq') - 1),
          switch (message.str('kind')) {
            'reply' => Message(
              message.str('text'),
              turn: t,
              messageKey: message['seq'].toString(),
            ),
            'media' when message.containsKey('attachment') => CardView(
              message.object('attachment'),
            ),
            'media' when message.containsKey('media') => CardView({
              ...message.object('media'),
              'kind': 'link',
            }),
            'event'
                when message.containsKey('task_card') ||
                    message.containsKey('proposal_card') =>
              TaskLink(message),
            'event' => Note(context.words.describe(message)),
            'thinking' || 'progress' => const SizedBox.shrink(),
            _ => CardView(message),
          },
          if (message['kind'] != 'reply' &&
              d.object('reactions').list('${message['seq']}').isNotEmpty)
            Text(d.object('reactions').list('${message['seq']}').join(' ')),
        ],
        for (final p in approvals) CardView(p, key: ValueKey(p['id'])),
        if (t.text.isNotEmpty && !messages.any((m) => m['kind'] == 'reply'))
          Message(t.text, turn: t),
        if (d.rows('member_reactions').isNotEmpty)
          Note(d.rows('member_reactions').map((r) => r.str('emoji')).join(' ')),
        if (d.object('failure').isNotEmpty) ...[
          Note(context.words.describe(d.object('failure'))),
          if (d.object('failure').containsKey('reason_key'))
            Note(context.words.reason(d.object('failure'))),
        ],
        for (final card in t.cards.where(
          (v) => !d.rows('permissions').contains(v),
        ))
          CardView(card, key: ValueKey(card['id'] ?? card)),
      ],
    );
  }
}
