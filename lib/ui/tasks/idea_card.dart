import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/lucide.dart';
import '../../app/theme.dart';
import '../../data/models/wire.dart';
import '../members/routine_schedule.dart';
import 'task_page.dart';
import 'tasks_model.dart';

class IdeaCard extends StatelessWidget {
  const IdeaCard(this.item, {super.key});
  final Json item;
  @override
  Widget build(BuildContext context) {
    final m = context.watch<TasksModel>(), w = context.words;
    final routine = item.object('routine');
    final liked = item['liked'] == true;
    Future<void> start() async {
      final id = await m.idea(item, 'start');
      if (id != null && context.mounted) openTask(context, id);
    }

    return SizedBox(
      width: double.infinity,
      child: Padding(
        padding: const EdgeInsets.all(gutter),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(item.str('title'), style: context.type.titleMedium),
            const SizedBox(height: gap),
            Text(item.str('reason')),
            if (routine.isNotEmpty) ...[
              Text(routine.str('prompt')),
              Text(
                [
                  routine.str('member_name'),
                  scheduleLabel(context, routine.object('schedule')),
                ].where((s) => s.isNotEmpty).join(' · '),
                style: context.type.bodySmall,
              ),
            ],
            for (final s in item.rows('steps')) ...[
              Text(
                [
                  s.str('member_name'),
                  s.str('goal'),
                ].where((v) => v.isNotEmpty).join(' · '),
                style: context.type.bodySmall,
              ),
              if (s.str('note').isNotEmpty)
                Text(s.str('note'), style: context.type.bodySmall),
            ],
            const SizedBox(height: gap),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 4,
              children: [
                FilledButton(
                  key: ValueKey('start-${item['id']}'),
                  onPressed: m.enabled ? start : null,
                  child: Text(w.tasksStart),
                ),
                TextButton(
                  onPressed: m.enabled ? () => m.idea(item, 'skip') : null,
                  child: Text(w.tasksSkip),
                ),
                IconButton(
                  tooltip: w.tasksLike,
                  isSelected: liked,
                  onPressed: m.enabled ? () => m.idea(item, 'like') : null,
                  icon: Icon(liked ? Icons.favorite : Lucide.like),
                ),
                IconButton(
                  tooltip: w.tasksDismiss,
                  onPressed: m.enabled ? () => m.idea(item, 'dismiss') : null,
                  icon: const Icon(Lucide.dislike),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
