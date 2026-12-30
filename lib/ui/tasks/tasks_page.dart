import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/lucide.dart';
import '../../app/theme.dart';
import '../../data/models/wire.dart';
import '../../data/repositories/phone_repository.dart';
import '../core/block.dart';
import '../core/connection_line.dart';
import '../core/face.dart';
import '../core/list_page.dart';
import '../core/sheet_bar.dart';
import '../core/wait.dart';
import 'idea_card.dart';
import 'task_page.dart';
import 'tasks_model.dart';

class TasksPage extends StatelessWidget {
  const TasksPage({super.key});
  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (context) => TasksModel(context.read()),
    child: Consumer<TasksModel>(
      builder: (context, m, _) {
        final w = context.words, data = m.overview;
        final jobs = m.repo.jobs;
        Widget group(String title, List<Widget> rows) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
              child: Text(title, style: context.type.titleMedium),
            ),
            Block(rows),
          ],
        );
        return ListPage(
          bar: sheetBar(context, w.tasksTasks, back: true),
          padding: const EdgeInsets.fromLTRB(gutter, 0, gutter, 36),
          children: [
            const ConnectionLine(),
            if (m.failed) Text(w.runError),
            if (data.isEmpty && m.busy)
              const Wait()
            else ...[
              group(w.tasksIdeas, [
                for (final item in data.rows('proposals'))
                  IdeaCard(item, key: ValueKey(item['id'])),
                if (data.rows('proposals').isEmpty)
                  ListTile(title: Text(w.tasksIdeasEmpty)),
              ]),
              if (jobs.isEmpty)
                group(w.tasksTasks, [ListTile(title: Text(w.tasksTasksEmpty))]),
              for (final (state, title) in [
                ('needs', w.tasksNeeds),
                ('review', w.tasksReview),
                ('running', w.tasksBusy),
                ('done', w.tasksDone),
              ])
                if (jobs.any((t) => t['state'] == state))
                  group(title, [
                    for (final t in jobs.where((j) => j['state'] == state))
                      ListTile(
                        leading: t.rows('members').isEmpty
                            ? null
                            : Face(
                                m.repo.member(
                                      t.rows('members').first.number('id'),
                                    ) ??
                                    Member(t.rows('members').first),
                                size: 36,
                              ),
                        title: Text(
                          t.str('title'),
                          style: context.type.titleMedium,
                        ),
                        subtitle: Text(
                          t.str('goal'),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: state == 'done'
                            ? const Icon(Lucide.check)
                            : Text(
                                w.tasksCount('${t['done']}', '${t['total']}'),
                              ),
                        onTap: () => openTask(context, t.number('id')),
                      ),
                  ]),
            ],
          ],
        );
      },
    ),
  );
}
