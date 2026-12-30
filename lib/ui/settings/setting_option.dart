import 'package:flutter/material.dart';

import '../core/chevron.dart';
import '../../app/theme.dart';

class SettingOption extends StatelessWidget {
  const SettingOption(
    this.title,
    this.value,
    this.page, {
    super.key,
    this.icon,
  });
  final String title, value;
  final Widget page;
  final Widget? icon;
  @override
  Widget build(BuildContext context) => ListTile(
    leading: icon,
    title: Text(title),
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (value.isNotEmpty)
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * .30,
            ),
            child: Text(
              value,
              style: context.type.bodySmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        const SizedBox(width: 6),
        const Chevron(),
      ],
    ),
    onTap: () =>
        Navigator.push<void>(context, MaterialPageRoute(builder: (_) => page)),
  );
}
