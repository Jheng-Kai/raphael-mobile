import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/theme.dart';
import '../../../data/models/wire.dart';

Future<void> openLink(String? value) async {
  final uri = Uri.tryParse(value ?? '');
  if (uri != null &&
      uri.host.isNotEmpty &&
      {'https', 'http'}.contains(uri.scheme)) {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

class LinkCard extends StatelessWidget {
  const LinkCard(this.card, {super.key});
  final Json card;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => openLink(card.str('url')),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (card.str('title').isNotEmpty)
            Text(card.str('title'), style: context.type.titleMedium),
          if (card.str('description').isNotEmpty) Text(card.str('description')),
          Text(card.str('url'), style: context.type.bodySmall),
        ],
      ),
    ),
  );
}
