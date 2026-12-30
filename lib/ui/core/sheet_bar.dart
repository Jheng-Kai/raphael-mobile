import 'package:flutter/material.dart';

import '../../app/lucide.dart';
import '../../app/theme.dart';
import 'float_button.dart';

AppBar fadeBar(
  BuildContext context,
  List<Widget> children, {
  double solid = .47,
}) {
  final color = context.colors.surface;
  return AppBar(
    automaticallyImplyLeading: false,
    clipBehavior: Clip.none,
    titleSpacing: rowInset,
    backgroundColor: color.withValues(alpha: 0),
    flexibleSpace: DecoratedBox(
      decoration: fadeDown(color, solid: solid),
      child: const SizedBox.expand(),
    ),
    title: Row(children: children),
  );
}

AppBar sheetBar(
  BuildContext context,
  String title, {
  bool back = false,
  VoidCallback? close,
  Widget? action,
}) => fadeBar(context, [
  FloatButton(
    back ? context.words.back : context.words.close,
    back ? const BackButtonIcon() : const Icon(Lucide.close, size: 24),
    close ?? () => Navigator.maybePop(context),
  ),
  const SizedBox(width: 16),
  Expanded(
    child: Text(
      title,
      style: context.type.titleMedium,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    ),
  ),
  ?action,
], solid: title.isEmpty ? .47 : .85);

Future<T?> showPanel<T>(
  BuildContext context,
  Widget page, {
  bool expandWithKeyboard = false,
  bool fullHeight = false,
}) => showModalBottomSheet<T>(
  context: context,
  useSafeArea: true,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  barrierColor: dimBehind(context),
  builder: (context) {
    final expanded =
        fullHeight ||
        expandWithKeyboard && MediaQuery.viewInsetsOf(context).bottom > 0;
    return LayoutBuilder(
      builder: (context, box) => Padding(
        padding: expanded
            ? EdgeInsets.zero
            : const EdgeInsets.fromLTRB(8, 0, 8, 8),
        child: SizedBox(
          height: expanded
              ? box.maxHeight
              : (box.maxHeight - 68).clamp(0.0, box.maxHeight),
          child: ClipRSuperellipse(
            borderRadius: sheetCorners,
            child: MediaQuery.removePadding(
              context: context,
              removeBottom: !expanded,
              child: Theme(data: sheetTheme(context), child: page),
            ),
          ),
        ),
      ),
    );
  },
);
