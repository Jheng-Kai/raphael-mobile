import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/lucide.dart';
import '../../app/theme.dart';
import '../../data/models/wire.dart';
import '../core/block.dart';
import '../core/connection_line.dart';
import '../core/list_page.dart';
import '../core/sheet_bar.dart';
import 'routine_model.dart';

import 'routine_schedule.dart';

class RoutineEditor extends StatelessWidget {
  const RoutineEditor(this.member, {super.key, this.routine});
  final Member member;
  final Json? routine;
  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (context) => RoutineModel(context.read(), member, routine),
    child: Consumer<RoutineModel>(
      builder: (context, m, _) {
        final w = context.words;
        final online = m.repo.online && !m.busy;
        Future<void> finish(Future<bool> result) async {
          if (await result && context.mounted) Navigator.pop(context);
        }

        return ListPage(
          bar: sheetBar(
            context,
            routine == null ? w.addRoutine : w.membersRoutineLine,
            back: true,
            action: FilledButton(
              key: const Key('save-routine'),
              onPressed: m.ready ? () => finish(m.save()) : null,
              child: Text(w.save),
            ),
          ),
          padding: const EdgeInsets.all(gutter),
          children: [
            const ConnectionLine(),
            if (m.failed) Text(m.running ? w.runError : w.saveFailed),
            Block([
              for (final title in [true, false])
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: gutter),
                  child: TextFormField(
                    key: Key(title ? 'routine-title' : 'routine-prompt'),
                    initialValue: title ? m.title : m.prompt,
                    readOnly: !online,
                    minLines: title ? 1 : 3,
                    maxLines: title ? 1 : null,
                    decoration: InputDecoration(
                      labelText: title ? w.approvalTitle : w.instructions,
                    ),
                    onChanged: (text) {
                      if (title) {
                        m.title = text;
                      } else {
                        m.prompt = text;
                      }
                      m.refresh();
                    },
                  ),
                ),
            ]),
            const SizedBox(height: 24),
            const RoutineSchedule(),
            if (routine != null) ...[
              const SizedBox(height: 24),
              Block([
                ListTile(
                  title: Text(w.runNow),
                  leading: const Icon(Lucide.play),
                  enabled: online,
                  onTap: () => finish(m.run()),
                ),
              ]),
            ],
          ],
        );
      },
    ),
  );
}
