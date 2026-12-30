import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/labels.dart';
import '../../app/lucide.dart';
import '../core/chevron.dart';
import '../../app/theme.dart';
import '../../data/models/wire.dart';
import '../../data/repositories/phone_repository.dart';
import '../core/block.dart';
import '../core/connection_line.dart';
import '../core/face.dart';
import '../core/list_page.dart';
import '../core/sheet_bar.dart';
import '../members/profile.dart';
import 'group_model.dart';
import 'group_editor.dart';

class GroupPage extends StatelessWidget {
  const GroupPage(this.original, {super.key});
  final Room original;
  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (context) => GroupModel(context.read(), original),
    child: Consumer<GroupModel>(
      builder: (context, m, _) {
        final w = context.words, r = m.room;
        return ListPage(
          bar: sheetBar(context, '', back: true),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          children: r == null
              ? [Center(child: Text(w.groupDeleted))]
              : [
                  const ConnectionLine(),
                  Center(child: Face(r, size: 100)),
                  const SizedBox(height: gutter),
                  Block([
                    ListTile(
                      title: Text(
                        r.name,
                        textAlign: TextAlign.center,
                        style: context.type.titleLarge,
                      ),
                    ),
                  ]),
                  const SizedBox(height: 18),
                  Block(indent: 60, [
                    for (final person in m.repo.participants(r))
                      ListTile(
                        leading: Face(person, size: 32),
                        title: Text(w.nameOf(person)),
                        trailing: const Chevron(),
                        onTap: () => Navigator.push<void>(
                          context,
                          MaterialPageRoute(builder: (_) => Profile(person)),
                        ),
                      ),
                    if (r.data['is_team'] != true)
                      ListTile(
                        textColor: context.action,
                        iconColor: context.action,
                        minLeadingWidth: 32,
                        leading: const Icon(Lucide.add),
                        title: Text(w.changePeople),
                        enabled: m.repo.online,
                        onTap: () =>
                            showPanel<Room>(context, GroupEditor(room: r)),
                      ),
                  ]),
                ],
        );
      },
    ),
  );
}
