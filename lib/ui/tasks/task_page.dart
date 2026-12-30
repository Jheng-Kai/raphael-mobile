import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/lucide.dart';
import '../../app/theme.dart';
import '../../data/models/wire.dart';
import '../../data/repositories/phone_repository.dart';
import '../conversation/conversation.dart';
import '../core/block.dart';
import '../core/connection_line.dart';
import '../core/list_page.dart';
import '../core/sheet_bar.dart';
import '../core/wait.dart';
import 'task_wait.dart';
import 'tasks_model.dart';

void openTask(BuildContext context, int id) => Navigator.push<void>(
  context,
  MaterialPageRoute(builder: (_) => TaskPage(id)),
);

class TaskPage extends StatelessWidget {
  const TaskPage(this.id, {super.key});
  final int id;
  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (context) => TasksModel(context.read(), id: id),
    child: Consumer<TasksModel>(
      builder: (context, m, _) {
        final t = m.task, w = context.words;
        final owner = Member({
          'id': 0,
          'main_conversation_id': t['conversation_id'],
        });
        return ListPage(
          bar: sheetBar(context, w.tasksTasks, back: true),
          padding: const EdgeInsets.fromLTRB(gutter, gap, gutter, 30),
          children: [
            const ConnectionLine(),
            if (m.failed) Text(w.runError),
            if (t.isEmpty)
              m.busy ? const Wait() : Center(child: Text(w.none))
            else ...[
              Text(t.str('title'), style: context.type.headlineSmall),
              const SizedBox(height: gap),
              Text(t.str('goal')),
              const SizedBox(height: 20),
              if (t.rows('steps').isNotEmpty)
                Block([
                  for (final step in t.rows('steps'))
                    Padding(
                      padding: const EdgeInsets.all(gutter),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            step.str('goal'),
                            style: context.type.titleMedium,
                          ),
                          if (step.str('note').isNotEmpty)
                            Text(step.str('note')),
                          const SizedBox(height: gap),
                          Text(
                            [
                              step.str('member_name'),
                              switch (step['state']) {
                                'running' => w.tasksStepRunning,
                                'wait' => w.tasksStepWaiting,
                                'done' => w.tasksDone,
                                _ => '',
                              },
                            ].where((v) => v.isNotEmpty).join(' · '),
                            style: context.type.bodySmall,
                          ),
                          if (step.str('result').isNotEmpty) ...[
                            const SizedBox(height: gap),
                            SelectableText(step.str('result')),
                          ],
                        ],
                      ),
                    ),
                ]),
              if (t.object('waiting').isNotEmpty) TaskWait(t.object('waiting')),
              const SizedBox(height: 20),
              if (t['state'] == 'review')
                FilledButton(
                  onPressed: m.enabled ? () => m.step('task_finish') : null,
                  child: Text(w.tasksFinish),
                ),
              if (m.repo.isTask(owner.thread))
                TextButton.icon(
                  onPressed: () => Navigator.push<void>(
                    context,
                    MaterialPageRoute(builder: (_) => Conversation(owner)),
                  ),
                  icon: const Icon(Lucide.chat),
                  label: Text(w.tasksOpenChat),
                ),
            ],
          ],
        );
      },
    ),
  );
}
