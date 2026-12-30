import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../app/labels.dart';
import '../../data/models/wire.dart';
import '../../data/repositories/phone_repository.dart';
import '../core/chevron.dart';
import '../core/connection_line.dart';
import '../core/list_page.dart';
import '../core/sheet_bar.dart';
import '../core/wait.dart';
import '../members/profile_model.dart';
import 'side_page.dart';

class SideList extends StatelessWidget {
  const SideList(this.member, {super.key});
  final Member member;
  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (context) => ProfileModel(context.read(), member, side: true),
    child: Consumer<ProfileModel>(
      builder: (context, m, _) {
        final w = context.words, t = m.member.thread;
        final chats = m.repo.chats(t);
        return ListPage(
          bar: sheetBar(context, w.sideChat, back: true),
          children: [
            const ConnectionLine(),
            if (chats.isEmpty)
              m.repo.sidesRead(t) || !m.repo.online
                  ? Center(child: Text(w.emptyMessages))
                  : const Wait(),
            for (final chat in chats)
              ListTile(
                title: Text(chat.str('question')),
                subtitle: Text(w.replies(chat)),
                trailing: const Chevron(),
                onTap: () => Navigator.push<void>(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        SidePage(m.member, t, chat.object('quote'), chat: chat),
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}
