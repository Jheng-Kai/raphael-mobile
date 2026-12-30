import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';

import '../../app/theme.dart';
import '../conversation/cards/link_card.dart';

class Markdown extends StatelessWidget {
  const Markdown(this.text, {super.key, this.selectable = false});
  final String text;
  final bool selectable;
  @override
  Widget build(BuildContext context) => MarkdownBody(
    data: text,
    selectable: selectable,
    softLineBreak: true,
    onTapLink: (_, url, _) => openLink(url),
    imageBuilder: (uri, title, alt) =>
        LinkCard({'url': uri.toString(), 'title': alt ?? title ?? uri.host}),
    styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
      p: context.type.bodyMedium,
      h1: context.type.titleLarge,
      h2: context.type.titleMedium,
      listBullet: context.type.bodyMedium?.copyWith(
        color: context.colors.onSurfaceVariant,
      ),
      tableHeadAlign: TextAlign.start,
      tableBorder: TableBorder(
        horizontalInside: BorderSide(color: context.colors.outlineVariant),
      ),
      tableColumnWidth: const FlexColumnWidth(),
      codeblockDecoration: BoxDecoration(
        color: context.colors.surfaceContainerLowest,
        borderRadius: quoteRadius,
      ),
      codeblockPadding: const EdgeInsets.all(gap),
    ),
  );
}
