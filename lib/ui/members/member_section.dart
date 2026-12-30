import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../data/models/wire.dart';
import '../conversation/cards/file_card.dart';
import '../core/block.dart';
import '../core/connection_line.dart';
import '../core/list_page.dart';
import '../core/sheet_bar.dart';
import '../core/wait.dart';
import 'profile_model.dart';

class MemberSection extends StatelessWidget {
  const MemberSection(this.member, {super.key, this.files = false});
  final Member member;
  final bool files;
  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (context) => ProfileModel(context.read(), member),
    child: Consumer<ProfileModel>(
      builder: (context, m, _) {
        final w = context.words,
            items = files
                ? m.info.rows('files')
                : [...m.info.rows('skills'), ...m.info.rows('commands')];
        return ListPage(
          bar: sheetBar(
            context,
            files ? w.files : w.skillsCommands,
            back: true,
          ),
          children: [
            const ConnectionLine(),
            Block([
              if (items.isEmpty)
                ListTile(
                  title:
                      m.info.containsKey(files ? 'files' : 'skills') ||
                          !m.repo.online
                      ? Text(files ? w.noFiles : w.noSkills)
                      : const Wait(),
                ),
              for (final info in items)
                if (files)
                  Padding(
                    padding: const EdgeInsets.all(gutter),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FileCard({...info, 'member_id': member.id}),
                    ),
                  )
                else
                  ListTile(
                    title: Text(info.str('name')),
                    subtitle: Text(info.str('description')),
                  ),
            ]),
          ],
        );
      },
    ),
  );
}
