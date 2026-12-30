import 'package:flutter/material.dart';

import '../../app/theme.dart';

class FloatButton extends StatelessWidget {
  const FloatButton(this.label, this.child, this.action, {super.key});
  final String label;
  final Widget child;
  final VoidCallback? action;
  @override
  Widget build(BuildContext context) => Tooltip(
    message: label,
    child: DecoratedBox(
      decoration: const ShapeDecoration(shape: pill, shadows: glassShadow),
      child: Material(
        color: context.colors.surfaceContainerLowest.withValues(
          alpha: glassOpacity,
        ),
        shape: pill,
        clipBehavior: Clip.antiAlias,
        child: BackdropFilter(
          filter: glass,
          child: InkWell(
            onTap: action,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              child: IconTheme.merge(
                data: const IconThemeData(size: 21),
                child: Center(widthFactor: 1, heightFactor: 1, child: child),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
