import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/labels.dart';
import '../../app/theme.dart';
import '../../data/models/wire.dart';
import '../../data/repositories/phone_repository.dart';
import '../conversation/cards/card_view.dart';
import '../conversation/conversation_model.dart';
import '../conversation/message.dart';
import '../conversation/note.dart';
import '../core/face.dart';
import '../core/time.dart';
import 'open_thread.dart';

class GroupMessage extends StatelessWidget {
  const GroupMessage(this.turn, {super.key, required this.time});
  final Turn turn;
  final bool time;
  @override
  Widget build(BuildContext context) {
    final m = context.watch<ConversationModel>(),
        w = context.words,
        d = turn.data;
    final mine = d['member_id'] == null;
    final author = mine ? null : m.repo.member(d.number('member_id'));
    final ref = d.object('reply_reference');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (time) Note(messageTime(context, turn.created, thread: true)),
        if (author != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(
              children: [
                Face(author, size: 28),
                const SizedBox(width: gap),
                Flexible(
                  child: Text(
                    w.nameOf(author),
                    style: context.type.titleSmall?.copyWith(
                      color: author.accent(context.colors.brightness),
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (turn.text.isNotEmpty)
          Message(
            turn.text,
            mine: mine,
            turn: turn,
            quote: ref.object('passage'),
          ),
        for (final file in d.rows('attachments'))
          Align(
            alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
            child: CardView(file),
          ),
        for (final card in turn.cards)
          CardView(
            card,
            key: ValueKey(card['id'] ?? card),
            actor: author == null ? null : w.nameOf(author),
          ),
        if (!m.inThread && d.number('reply_count') > 0)
          TextButton(
            onPressed: () => openThread(context, turn),
            child: Text(
              w.replies(d),
              style: context.type.bodySmall?.copyWith(color: mentionColor),
            ),
          ),
        if (d.rows('member_reactions').isNotEmpty)
          Text(d.rows('member_reactions').map((r) => r.str('emoji')).join(' ')),
      ],
    );
  }
}
