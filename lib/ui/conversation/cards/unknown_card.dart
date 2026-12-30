import 'package:flutter/material.dart';

import '../../../app/labels.dart';
import '../../../app/theme.dart';
import '../../../data/models/wire.dart';

class UnknownCard extends StatelessWidget {
  const UnknownCard(this.card, {super.key});
  final Json card;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(context.words.describe(card), style: context.type.titleMedium),
      Text(context.words.openOnComputer, style: context.type.bodySmall),
    ],
  );
}
