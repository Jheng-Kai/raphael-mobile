import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/chevron.dart';
import '../../app/theme.dart';
import '../../data/models/wire.dart';
import '../../data/repositories/phone_repository.dart';
import '../core/block.dart';
import 'idea_card.dart';
import 'task_page.dart';
import 'tasks_model.dart';
import 'tasks_page.dart';

class TaskLink extends StatelessWidget {
  const TaskLink(this.event, {super.key});
  final Json event;
  @override
  Widget build(BuildContext context) {
    final w = context.words, repo = context.watch<PhoneRepository>();
    final task = event.object('task_card'),
        proposal = event.object('proposal_card');
    final idea = repo.overview
        .rows('proposals')
        .where((p) => p['id'] == proposal['proposal_id'])
        .firstOrNull;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: gap),
      child: Block([
        if (task.isNotEmpty)
          ListTile(
            title: Text(task.str('title'), style: context.type.titleMedium),
            subtitle: Text(task.str('text')),
            trailing: const Chevron(),
            onTap: () => openTask(context, task.number('task_id')),
          )
        else if (idea != null)
          ChangeNotifierProvider(
            create: (_) => TasksModel(repo, load: false),
            child: IdeaCard(idea),
          )
        else
          ListTile(
            title: Text(proposal.str('title'), style: context.type.titleMedium),
            subtitle: Text(proposal.str('reason')),
            trailing: Tooltip(message: w.tasksIdeas, child: const Chevron()),
            onTap: () => Navigator.push<void>(
              context,
              MaterialPageRoute(builder: (_) => const TasksPage()),
            ),
          ),
      ]),
    );
  }
}
