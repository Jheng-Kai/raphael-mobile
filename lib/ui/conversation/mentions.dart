import 'package:flutter/material.dart';

import '../../app/labels.dart';
import '../../app/lucide.dart';
import '../../app/theme.dart';
import '../../data/models/wire.dart';
import '../../data/repositories/phone_repository.dart';
import '../core/face.dart';
import 'conversation_model.dart';

class Mentions extends StatelessWidget {
  const Mentions(this.model, {super.key});
  final ConversationModel model;
  @override
  Widget build(BuildContext context) {
    final m = model, person = m.member, w = context.words;
    final targets = <String, Member?>{
      w.everyone: null,
      for (final member
          in person is Room ? m.repo.participants(person) : m.repo.members)
        w.nameOf(member): member,
    };
    m.input.names = targets.keys;
    final match = m.input.match;
    if (match == null) return const SizedBox.shrink();
    final prefix = match[1]!.toLowerCase();
    final visible = targets.entries
        .where((e) => e.key.toLowerCase().startsWith(prefix))
        .toList();
    if (visible.isEmpty) return const SizedBox.shrink();
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        width: messageWidth,
        margin: const EdgeInsets.only(bottom: gap),
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .23,
        ),
        decoration: BoxDecoration(
          color: context.colors.surfaceContainerLowest,
          borderRadius: radius,
          boxShadow: shadow,
        ),
        child: Material(
          color: Colors.transparent,
          clipBehavior: Clip.antiAlias,
          borderRadius: radius,
          child: ListView.separated(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            itemCount: visible.length,
            separatorBuilder: (_, _) => const Divider(indent: 48),
            itemBuilder: (_, index) {
              final entry = visible[index];
              return ListTile(
                leading: entry.value == null
                    ? const Icon(Lucide.people)
                    : Face(entry.value!, size: 24),
                title: Text(entry.key),
                onTap: () => m.input.insert(entry.key),
              );
            },
          ),
        ),
      ),
    );
  }
}
