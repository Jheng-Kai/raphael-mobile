import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/labels.dart';
import '../../app/theme.dart';
import '../../data/models/wire.dart';
import '../../data/repositories/phone_repository.dart';
import '../conversation/cards/card_view.dart';
import '../conversation/conversation.dart';
import '../conversation/conversation_model.dart';
import '../core/block.dart';
import 'tasks_model.dart';

class TaskWait extends StatelessWidget {
  const TaskWait(this.wait, {super.key});
  final Json wait;
  @override
  Widget build(BuildContext context) {
    final m = context.watch<TasksModel>(), w = context.words;
    final fields = wait.object('fields');
    final member = m.repo.member(wait.number('member_id'));
    final card = m.repo.questionFor(wait);
    final step = {'step_id': wait['step_id']};
    String field(Object? value) =>
        value is List<Object?> ? value.join(', ') : value?.toString() ?? '';
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: switch (wait['kind']) {
        'create_member' => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(w.tasksNewMember, style: context.type.titleMedium),
            const SizedBox(height: gap),
            Block([
              for (final (key, name) in [
                ('name', w.tasksFieldname),
                ('role', w.tasksFieldrole),
                ('instructions', w.tasksFieldinstructions),
                ('group', w.tasksFieldgroup),
                ('tools', w.tasksFieldtools),
                ('routine', w.tasksFieldroutine),
                ('limits', w.tasksFieldlimits),
              ])
                if (field(fields[key]).isNotEmpty)
                  ListTile(
                    title: Text(name, style: context.type.bodySmall),
                    subtitle: Text(
                      field(fields[key]),
                      style: context.type.bodyMedium,
                    ),
                  ),
            ]),
            const SizedBox(height: gap),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: gap,
              children: [
                TextButton(
                  onPressed: m.enabled
                      ? () =>
                            m.step('step_answer', {...step, 'approved': false})
                      : null,
                  child: Text(w.tasksDecline),
                ),
                FilledButton(
                  onPressed: m.enabled
                      ? () => m.step('step_answer', {...step, 'approved': true})
                      : null,
                  child: Text(w.tasksCreate),
                ),
              ],
            ),
          ],
        ),
        'stuck' => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(w.tasksStuckTitle, style: context.type.titleMedium),
            const SizedBox(height: gap),
            Block([
              for (final c in wait.rows('candidates'))
                ListTile(
                  title: Text(w.tasksAssign(c.str('name'))),
                  subtitle: c['tried'] == true ? Text(w.tasksTried) : null,
                  enabled: m.enabled,
                  onTap: () =>
                      m.step('step_assign', {...step, 'member_id': c['id']}),
                ),
            ]),
          ],
        ),
        _ when member != null && card != null => ChangeNotifierProvider(
          key: ValueKey(card['id']),
          create: (_) => ConversationModel.forCard(m.repo, member),
          child: CardView(card, actor: w.nameOf(member)),
        ),
        _ when member != null => ListTile(
          title: Text(w.tasksElsewhere(w.nameOf(member))),
          onTap: () => Navigator.push<void>(
            context,
            MaterialPageRoute(builder: (_) => Conversation(member)),
          ),
        ),
        _ => Text(w.openOnComputer),
      },
    );
  }
}
