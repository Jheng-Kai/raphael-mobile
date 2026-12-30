import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../core/block.dart';

class MemberFields extends StatelessWidget {
  const MemberFields(this.name, this.role, this.change, {super.key});
  final String name, role;
  final void Function(String, String)? change;
  @override
  Widget build(BuildContext context) {
    Widget field(String key, String label, String value) => Semantics(
      label: label,
      child: TextFormField(
        key: ValueKey(key),
        initialValue: value,
        readOnly: change == null,
        textAlign: TextAlign.center,
        style: key == 'name' ? context.type.titleLarge : context.type.bodySmall,
        decoration: InputDecoration(
          hintText: label,
          contentPadding: const EdgeInsets.all(14),
        ),
        onChanged: (v) => change?.call(key, v.trim()),
      ),
    );
    return Block([
      field('name', context.words.membersName, name),
      field('role', context.words.role, role),
    ]);
  }
}
