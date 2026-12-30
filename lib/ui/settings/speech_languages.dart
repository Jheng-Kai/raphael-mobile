import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/lucide.dart';
import '../../app/theme.dart';
import '../../data/models/wire.dart';
import '../core/block.dart';
import '../core/connection_line.dart';
import '../core/list_page.dart';
import '../core/sheet_bar.dart';
import 'settings_model.dart';

class SpeechLanguages extends StatefulWidget {
  const SpeechLanguages({super.key});
  @override
  State<SpeechLanguages> createState() => _SpeechLanguagesState();
}

class _SpeechLanguagesState extends State<SpeechLanguages> {
  String? message;
  @override
  Widget build(BuildContext context) {
    final m = context.watch<SettingsModel>(), w = context.words;
    final selected = m.shared.list('languages').whereType<String>().toList();
    final limit = speechCatalog.number('limit');
    return ListPage(
      bar: sheetBar(context, w.transcriptionTitle, back: true),
      padding: const EdgeInsets.all(gutter),
      children: [
        const ConnectionLine(),
        if (m.failed) Text(w.saveFailed),
        if (message != null) Text(message!),
        for (final group in speechCatalog.rows('groups')) ...[
          Block([
            for (final item in group.rows('variants'))
              ListTile(
                title: Text(m.languageName(w, item.str('id'))),
                enabled: m.editable,
                selected: selected.contains(item['id']),
                trailing: selected.contains(item['id'])
                    ? const Icon(Lucide.check)
                    : null,
                onTap: () {
                  final id = item.str('id');
                  final next = [...selected];
                  final index = next.indexWhere(
                    (value) =>
                        group.rows('variants').any((v) => v['id'] == value),
                  );
                  if (index < 0) {
                    next.add(id);
                  } else if (next[index] == id) {
                    next.removeAt(index);
                  } else {
                    next[index] = id;
                  }
                  setState(
                    () => message = next.isEmpty
                        ? w.languagesOne
                        : next.length > limit
                        ? w.languagesLimit(limit.toString())
                        : null,
                  );
                  if (message == null) m.update('languages', next);
                },
              ),
          ]),
          const SizedBox(height: gutter),
        ],
      ],
    );
  }
}
