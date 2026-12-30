import 'package:flutter/material.dart';

import '../../app/theme.dart';

class Block extends StatelessWidget {
  const Block(this.rows, {super.key, this.indent = gutter});
  final List<Widget> rows;
  final double indent;
  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.surfaceContainer,
    shape: const RoundedSuperellipseBorder(borderRadius: blockRadius),
    clipBehavior: Clip.antiAlias,
    child: Column(
      children: [
        for (final (i, row) in rows.indexed) ...[
          if (i > 0) Divider(indent: indent),
          row,
        ],
      ],
    ),
  );
}
