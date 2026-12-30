import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/labels.dart';
import '../../app/lucide.dart';
import '../../app/theme.dart';
import '../../data/repositories/phone_repository.dart';
import '../core/connection_line.dart';
import '../core/face.dart';
import '../core/float_button.dart';
import '../members/profile.dart';
import '../computer/computer_page.dart';
import '../groups/group_page.dart';
import '../../data/models/wire.dart';
import 'conversation_model.dart';

class ThreadBar extends StatelessWidget {
  const ThreadBar({super.key});
  @override
  Widget build(BuildContext context) {
    final m = context.watch<ConversationModel>();
    final w = context.words;
    final title = m.repo.taskIn(m.thread)?.str('title') ?? w.nameOf(m.member);
    final more = m.repo.isTask(m.thread)
        ? null
        : () => Navigator.push<void>(
            context,
            MaterialPageRoute(
              builder: (_) => switch (m.member) {
                final Room room => GroupPage(room),
                final person => Profile(person),
              },
            ),
          );

    return DecoratedBox(
      decoration: fadeDown(context.colors.surface),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(rowInset, 6, rowInset, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  FloatButton(
                    w.back,
                    const BackButtonIcon(),
                    () => Navigator.maybePop(context),
                  ),
                  if (!m.inThread) ...[
                    const SizedBox(width: gap),
                    Expanded(
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: FloatButton(
                          title,
                          Padding(
                            padding: const EdgeInsetsDirectional.only(
                              start: 10,
                              end: 15,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Face(m.member, size: 28, moving: m.member.busy),
                                const SizedBox(width: gap),
                                Flexible(
                                  child: Text(
                                    title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: context.type.titleMedium,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          more,
                        ),
                      ),
                    ),
                    const SizedBox(width: gap),
                    if (m.repo.canWatch(m.thread))
                      FloatButton(
                        w.desktopOpen,
                        const Icon(Lucide.monitor),
                        () async {
                          final repo = m.repo;
                          if (repo.viewing != m.thread) return;
                          m.leave();
                          var opened = false;
                          try {
                            await repo.protectPicture(true);
                            if (!context.mounted ||
                                !repo.foreground ||
                                !repo.canWatch(m.thread)) {
                              return;
                            }
                            final route = MaterialPageRoute<void>(
                              builder: (_) => ComputerPage(m.member, m.thread),
                            );
                            opened = true;
                            await Navigator.push<void>(context, route);
                            await route.completed;
                          } finally {
                            await repo.protectPicture(false);
                            if (!opened && context.mounted) m.resume();
                          }
                        },
                      )
                    else if (more != null)
                      FloatButton(
                        w.more,
                        const Icon(Lucide.more, size: 18),
                        more,
                      ),
                  ],
                ],
              ),
              const ConnectionLine(),
            ],
          ),
        ),
      ),
    );
  }
}
