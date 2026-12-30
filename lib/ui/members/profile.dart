import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/lucide.dart';
import '../core/chevron.dart';
import '../../app/theme.dart';
import '../../data/models/wire.dart';
import '../core/block.dart';
import '../core/connection_line.dart';
import '../core/face.dart';
import '../core/float_button.dart';
import '../core/list_page.dart';
import '../core/section_label.dart';
import '../core/sheet_bar.dart';
import '../core/wait.dart';
import '../models/model_picker.dart';
import '../side/side_list.dart';
import 'look.dart';
import 'member_fields.dart';
import 'member_section.dart';
import 'instructions.dart';
import 'profile_model.dart';
import 'routine_editor.dart';
import 'routine_schedule.dart';

class Profile extends StatelessWidget {
  const Profile(this.member, {super.key});
  final Member member;
  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (context) => ProfileModel(context.read(), member),
    child: Consumer<ProfileModel>(
      builder: (context, m, _) {
        final w = context.words, person = m.member;
        if (!m.repo.members.any((value) => value.id == member.id)) {
          return Scaffold(
            appBar: sheetBar(context, '', back: true),
            body: Center(child: Text(w.none)),
          );
        }
        final active = m.repo.online && !m.busy, raphael = person.id == 0;
        final routines = m.info.rows('routines');
        void open(Widget page) => Navigator.push<void>(
          context,
          MaterialPageRoute(builder: (_) => page),
        );
        Widget option(IconData icon, String name, Widget page) => ListTile(
          leading: Icon(icon),
          title: Text(name),
          trailing: const Chevron(),
          onTap: () => open(page),
        );
        final menu = PopupMenuButton<String>(
          tooltip: w.more,
          constraints: const BoxConstraints.tightFor(width: 230),
          onSelected: (value) async {
            if (value == 'delete') {
              await showDialog<void>(
                context: context,
                builder: (context) => AlertDialog.adaptive(
                  title: Text(
                    w.deleteOnComputer,
                    style: context.type.titleMedium,
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(w.close),
                    ),
                  ],
                ),
              );
            } else if (await m.edit({
                  value: value == 'hidden' || !person.pinned,
                }) &&
                value == 'hidden' &&
                context.mounted) {
              Navigator.popUntil(context, (r) => r.isFirst);
            }
          },
          itemBuilder: (_) => [
            PopupMenuItem(
              value: 'pinned',
              enabled: active,
              child: Row(
                children: [
                  const Icon(Lucide.pin),
                  const SizedBox(width: 12),
                  Expanded(child: Text(person.pinned ? w.unpin : w.pin)),
                ],
              ),
            ),
            if (person.data['chief'] != true) ...[
              PopupMenuItem(
                value: 'hidden',
                enabled: active,
                child: Row(
                  children: [
                    const Icon(Lucide.hide),
                    const SizedBox(width: 12),
                    Expanded(child: Text(w.hide)),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Lucide.trash, color: context.colors.error),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        w.deleteMember,
                        style: context.type.bodyMedium?.copyWith(
                          color: context.colors.error,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
          child: FloatButton(w.more, const Icon(Lucide.more, size: 18), null),
        );
        return ListPage(
          bar: sheetBar(
            context,
            '',
            back: true,
            action: raphael
                ? null
                : m.changes.isEmpty
                ? menu
                : FilledButton(
                    onPressed: !active || m.changes['name'] == ''
                        ? null
                        : () async {
                            if (await m.edit({...m.changes})) {
                              m.changes.clear();
                              m.refresh();
                            }
                          },
                    child: Text(w.save),
                  ),
          ),
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 30),
          children: [
            const ConnectionLine(),
            if (m.failed) Text(w.runError, textAlign: TextAlign.center),
            if (raphael) ...[
              Center(child: Face(person, size: 98)),
              const SizedBox(height: 16),
              Text(
                w.raphael,
                textAlign: TextAlign.center,
                style: context.type.titleLarge,
              ),
            ] else ...[
              Center(
                child: Semantics(
                  label: w.portrait,
                  button: true,
                  child: InkWell(
                    onTap: active ? m.photo : null,
                    child: Face(person, size: 98),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              MemberFields(person.name, person.title, active ? m.change : null),
              const SizedBox(height: 26),
              Look(
                person.avatar,
                active ? (key) => m.edit({'avatar': key}) : null,
              ),
            ],
            const SizedBox(height: 18),
            Block(indent: iconIndent, [
              option(Lucide.instructions, w.instructions, Instructions(person)),
              ListTile(
                leading: const Icon(Lucide.sparkles),
                title: Text(w.chooseTitle),
                trailing: const Chevron(),
                onTap: () => showPanel<void>(context, ModelPicker(person.id)),
              ),
              option(
                Lucide.folder,
                w.files,
                MemberSection(person, files: true),
              ),
              option(Lucide.skills, w.skillsCommands, MemberSection(person)),
              if (person.thread.conversation != 0)
                option(Lucide.side, w.sideChat, SideList(person)),
            ]),
            const SizedBox(height: 18),
            SectionLabel(w.membersRoutines),
            Block(indent: iconIndent, [
              if (routines.isEmpty)
                ListTile(
                  title: !m.info.containsKey('routines') && m.repo.online
                      ? const Wait()
                      : Text(w.noRoutines, style: context.type.bodySmall),
                ),
              for (final r in routines)
                ListTile(
                  leading: Icon(
                    r['enabled'] == true ? Lucide.clock : Lucide.pause,
                  ),
                  title: Text(r.str('title')),
                  subtitle: Text(scheduleLabel(context, r.object('schedule'))),
                  trailing: const Chevron(),
                  onTap: () => open(RoutineEditor(person, routine: r)),
                ),
              ListTile(
                enabled: active,
                textColor: context.action,
                iconColor: context.action,
                leading: const Icon(Lucide.add),
                title: Text(w.addRoutine),
                onTap: () => open(RoutineEditor(person)),
              ),
            ]),
            if (m.busy) const Wait(),
          ],
        );
      },
    ),
  );
}
