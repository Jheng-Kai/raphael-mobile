import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/lucide.dart';
import '../../app/theme.dart';
import '../../data/models/wire.dart';
import '../core/block.dart';
import '../core/section_label.dart';
import '../core/connection_line.dart';
import '../core/list_page.dart';
import '../core/sheet_bar.dart';
import '../core/wait.dart';
import 'choices_model.dart';
import 'provider_mark.dart';

class ModelPicker extends StatelessWidget {
  const ModelPicker(this.id, {super.key});
  final int id;

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (context) => ChoicesModel(context.read(), id),
    child: Consumer<ChoicesModel>(
      builder: (context, m, _) {
        final w = context.words;
        final sources = m.choices.rows('sources');
        final levels = m.model.rows('efforts');
        String level(String name) => switch (name) {
          'none' => w.chooseNone,
          'minimal' => w.chooseMinimal,
          'low' => w.chooseLow,
          'medium' => w.chooseMedium,
          'high' => w.chooseHigh,
          'xhigh' => w.chooseXhigh,
          'max' => w.chooseMax,
          'ultra' => w.chooseUltra,
          'persistent' => w.choosePersistent,
          _ => name,
        };
        Widget? reason(Json item) => switch (item['reason_key']) {
          'chooser.off' => Text(w.chooseOff(item.object('params').str('p0'))),
          'picker.reasonJson' => Text(w.reasonJson),
          'picker.reasonReasoning' => Text(w.reasonReasoning),
          'picker.reasonReasoningSetting' => Text(w.reasonReasoningSetting),
          'picker.reasonMaxTokens' => Text(w.reasonMaxTokens),
          'picker.reasonImages' => Text(w.reasonImages),
          'picker.reasonOther' => Text(w.reasonOther),
          'missing.modelFormat' => Text(w.formatUnavailable),
          _ => null,
        };
        return ListPage(
          bar: sheetBar(context, w.chooseTitle),
          padding: const EdgeInsets.symmetric(horizontal: gutter),
          children: [
            const ConnectionLine(),
            if (m.failed) Text(w.runError, textAlign: TextAlign.center),
            if (sources.isEmpty)
              m.busy ? const Wait() : Center(child: Text(w.chooseEmpty)),
            for (final source in sources) ...[
              ListTile(
                leading: ProviderMark(source.str('kind')),
                title: Text(
                  source.str('name'),
                  style: context.type.titleMedium,
                ),
                subtitle: reason(source),
              ),
              if (source.rows('models').isNotEmpty)
                Block([
                  for (final model in source.rows('models'))
                    ListTile(
                      enabled:
                          m.enabled &&
                          source['available'] == true &&
                          model['available'] == true,
                      title: Text(model.str('name')),
                      subtitle: reason(model),
                      selected: model['id'] == m.current,
                      trailing: model['id'] == m.current
                          ? const Icon(Lucide.check)
                          : null,
                      onTap: () => m.choose(model.str('id')),
                    ),
                ]),
              const SizedBox(height: 16),
            ],
            if (levels.isNotEmpty) ...[
              SectionLabel(w.chooserEffort),
              Block([
                for (final l in levels)
                  ListTile(
                    key: ValueKey('effort-${l['id']}'),
                    title: Text(level(l.str('id'))),
                    enabled: m.enabled && m.model['available'] == true,
                    trailing: l['id'] == m.level
                        ? const Icon(Lucide.check)
                        : null,
                    selected: l['id'] == m.level,
                    onTap: () => m.depth(l.str('id')),
                  ),
              ]),
            ],
            const SizedBox(height: 20),
            if (sources.isNotEmpty)
              FilledButton(
                key: const Key('choose-model'),
                onPressed: m.canSave
                    ? () async {
                        if (await m.apply() && context.mounted) {
                          Navigator.pop(context);
                        }
                      }
                    : null,
                child: Text(w.chooseUse),
              ),
            const SizedBox(height: 24),
          ],
        );
      },
    ),
  );
}
