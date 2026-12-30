import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../data/models/wire.dart';
import '../core/block.dart';
import '../core/connection_line.dart';
import '../core/list_page.dart';
import '../core/sheet_bar.dart';
import '../core/wait.dart';
import 'profile_model.dart';

class Instructions extends StatelessWidget {
  const Instructions(this.member, {super.key});
  final Member member;
  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (context) => ProfileModel(context.read(), member),
    child: Consumer<ProfileModel>(
      builder: (context, m, _) {
        final w = context.words;
        final words = m.info.str('instructions');
        final ready = m.info.containsKey('instructions');
        final active = m.repo.online && !m.busy && ready;
        final changed = m.changes.containsKey('instructions');
        return ListPage(
          bar: sheetBar(
            context,
            w.instructions,
            back: true,
            action: changed
                ? FilledButton(
                    onPressed: active
                        ? () async {
                            if (await m.edit({...m.changes}) &&
                                context.mounted) {
                              Navigator.pop(context);
                            }
                          }
                        : null,
                    child: Text(w.save),
                  )
                : null,
          ),
          children: [
            const ConnectionLine(),
            if (m.failed) Text(w.saveFailed),
            if (!ready &&
                m.repo.online &&
                m.repo.members.any((v) => v.id == member.id))
              const Wait()
            else
              Block([
                Padding(
                  padding: const EdgeInsets.all(gutter),
                  child: Semantics(
                    label: w.instructions,
                    child: TextFormField(
                      key: ValueKey(words),
                      initialValue:
                          m.changes['instructions'] as String? ?? words,
                      readOnly: !active,
                      minLines: 5,
                      maxLines: null,
                      style: context.type.bodyMedium,
                      decoration: InputDecoration(hintText: w.none),
                      onChanged: (value) => m.change('instructions', value),
                    ),
                  ),
                ),
              ]),
          ],
        );
      },
    ),
  );
}
