import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../data/models/wire.dart';
import 'draft_card.dart';
import 'file_card.dart';
import 'link_card.dart';
import 'permission_card.dart';
import 'picture_card.dart';
import 'question_card.dart';
import 'unknown_card.dart';

class CardView extends StatelessWidget {
  const CardView(this.card, {this.actor, super.key});
  final String? actor;
  final Json card;
  @override
  Widget build(BuildContext context) {
    final c = card;
    if (c['state'] == 'cancelled') return const SizedBox.shrink();
    final child = switch (c) {
      {'open_computer': true} => UnknownCard(c),
      {'kind': 'ask_owner'} => QuestionCard(c),
      {'kind': 'email' || 'slack', 'body': String()} => DraftCard(c),
      {'source': 'ask' || 'background', 'facts': Json()} => PermissionCard(
        c,
        actor: actor,
      ),
      {'kind': 'link'} => LinkCard(c),
      {'id': String(), 'mime': final String mime} =>
        mime.startsWith('image/') ? PictureCard(c) : FileCard(c),
      _ => UnknownCard(c),
    };
    final inset = child is PictureCard
        ? 0.0
        : child is FileCard
        ? 10.0
        : 14.0;
    return Container(
      constraints: const BoxConstraints(maxWidth: messageWidth),
      width: child is FileCard ? null : double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: EdgeInsets.all(inset),
      clipBehavior: Clip.antiAlias,
      decoration: ShapeDecoration(
        shape: const RoundedSuperellipseBorder(borderRadius: radius),
        color: context.colors.surfaceContainer,
      ),
      child: child,
    );
  }
}
