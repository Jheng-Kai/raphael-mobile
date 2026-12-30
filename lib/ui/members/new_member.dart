import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../app/labels.dart';
import '../../data/models/wire.dart';
import '../core/connection_line.dart';
import '../core/face.dart';
import '../core/sheet_bar.dart';
import '../core/wait.dart';
import 'look.dart';
import 'member_fields.dart';
import 'new_member_model.dart';

class NewMember extends StatelessWidget {
  const NewMember({super.key});
  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (context) => NewMemberModel(context.read()),
    child: Consumer<NewMemberModel>(
      builder: (context, m, _) {
        final w = context.words, choices = artwork.rows('suggestions');
        String label(Json row, String key) =>
            w.describe({'title_key': row[key]});
        final custom = m.custom || choices.isEmpty;
        final choice = custom ? null : choices[m.index];
        final name = choice == null
            ? m.values.str('name')
            : label(choice, 'name');
        final ready = name.isNotEmpty && m.repo.online && !m.busy;
        return Scaffold(
          appBar: sheetBar(context, ''),
          body: Column(
            children: [
              const ConnectionLine(),
              Expanded(
                child: custom
                    ? ListView(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        children: [
                          Center(
                            child: Face(
                              Member({
                                'id': -1,
                                'avatar': m.values.str('avatar'),
                              }),
                              size: 112,
                            ),
                          ),
                          const SizedBox(height: 22),
                          MemberFields(
                            m.values.str('name'),
                            m.values.str('role'),
                            m.change,
                          ),
                          const SizedBox(height: 22),
                          Look(
                            m.values.str('avatar'),
                            (v) => m.change('avatar', v),
                          ),
                        ],
                      )
                    : PageView.builder(
                        itemCount: choices.length,
                        onPageChanged: (i) {
                          m.index = i;
                          m.refresh();
                        },
                        itemBuilder: (context, i) {
                          final row = choices[i];
                          return LayoutBuilder(
                            builder: (context, box) => SingleChildScrollView(
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  minHeight: box.maxHeight,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    26,
                                    18,
                                    26,
                                    88,
                                  ),
                                  child: Column(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        w.newMember,
                                        textAlign: TextAlign.center,
                                        style: context.type.titleLarge
                                            ?.copyWith(
                                              fontSize: sheetTitleSize,
                                            ),
                                      ),
                                      Face(
                                        Member({
                                          'id': -1,
                                          'avatar': row['avatar'],
                                        }),
                                        size: 176,
                                      ),
                                      Column(
                                        children: [
                                          Text(
                                            label(row, 'name'),
                                            style: context.type.titleLarge,
                                            textAlign: TextAlign.center,
                                          ),
                                          const SizedBox(height: gap),
                                          Text(
                                            label(row, 'instructions'),
                                            style: context.type.bodySmall,
                                            textAlign: TextAlign.center,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
              if (!custom)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (final (i, _) in choices.indexed)
                      Padding(
                        padding: const EdgeInsets.all(3),
                        child: Icon(
                          Icons.circle,
                          size: 6,
                          color: i == m.index
                              ? context.colors.onSurface
                              : context.colors.outlineVariant,
                        ),
                      ),
                  ],
                ),
              if (m.failed) Text(w.runError),
              if (m.busy) const Wait(),
              Padding(
                padding: const EdgeInsets.fromLTRB(30, 16, 30, 6),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    key: const Key('create-member'),
                    onPressed: !ready
                        ? null
                        : () async {
                            final result = await m.create({
                              'name': name,
                              'role': choice == null
                                  ? m.values.str('role')
                                  : label(choice, 'role'),
                              'avatar': choice == null
                                  ? m.values.str('avatar')
                                  : choice.str('avatar'),
                            });
                            if (result != null && context.mounted) {
                              Navigator.pop(context, result);
                            }
                          },
                    child: Text(w.create),
                  ),
                ),
              ),
              if (choices.isNotEmpty)
                TextButton(
                  onPressed: m.busy
                      ? null
                      : () {
                          m.index = 0;
                          m.custom = !m.custom;
                          m.refresh();
                        },
                  child: Text(
                    custom ? w.gallery : w.customMember,
                    style: context.type.bodySmall,
                  ),
                ),
              const SizedBox(height: 14),
            ],
          ),
        );
      },
    ),
  );
}
