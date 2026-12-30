import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/labels.dart';
import '../../app/theme.dart';
import '../../data/models/wire.dart';
import '../../data/repositories/phone_repository.dart';
import '../core/connection_line.dart';
import '../core/face.dart';
import '../core/list_page.dart';
import '../core/sheet_bar.dart';
import 'group_model.dart';

class GroupEditor extends StatelessWidget {
  const GroupEditor({this.room, super.key});
  final Room? room;
  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (context) => GroupModel(context.read(), room),
    child: Consumer<GroupModel>(
      builder: (context, m, _) {
        final w = context.words;
        final ready = m.repo.online && !m.busy && m.selected.length >= 2;
        return ListPage(
          bar: sheetBar(
            context,
            room == null ? w.newGroup : w.changePeople,
            action: FilledButton(
              onPressed: !ready
                  ? null
                  : () async {
                      final result = await m.save();
                      if (result != null && context.mounted) {
                        Navigator.pop(context, result);
                      }
                    },
              child: Text(room == null ? w.create : w.save),
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: gutter),
          children: [
            const ConnectionLine(),
            if (m.failed) Text(w.runError),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: context.colors.surfaceContainer,
                borderRadius: radius,
              ),
              child: Wrap(
                spacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(w.participants, style: context.type.bodySmall),
                  for (final id in m.selected)
                    if (m.repo.member(id) case final person?)
                      InputChip(
                        shape: pill,
                        side: BorderSide.none,
                        backgroundColor: context.colors.surfaceContainerHigh,
                        label: Text(
                          w.nameOf(person),
                          overflow: TextOverflow.ellipsis,
                        ),
                        avatar: Face(person, size: 22),
                        onDeleted: id == m.lead ? null : () => m.toggle(id),
                      ),
                  SizedBox(
                    width: 110,
                    child: TextField(
                      decoration: InputDecoration(hintText: w.search),
                      onChanged: (v) {
                        m.filter = v;
                        m.refresh();
                      },
                    ),
                  ),
                ],
              ),
            ),
            if (room != null)
              TextFormField(
                initialValue: m.name,
                decoration: InputDecoration(labelText: w.groupName),
                onChanged: (v) => m.name = v,
              ),
            const SizedBox(height: 18),
            if (m.candidates.isEmpty && m.filter.isNotEmpty) Text(w.noMatch),
            for (final person in m.candidates)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Face(person, size: 42),
                title: Text(w.nameOf(person)),
                onTap: () => m.toggle(person.id),
              ),
          ],
        );
      },
    ),
  );
}
