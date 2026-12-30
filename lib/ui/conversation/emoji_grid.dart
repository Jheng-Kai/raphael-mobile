import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme.dart';
import '../../data/models/wire.dart';
import '../core/float_button.dart';
import '../core/search_field.dart';
import '../core/wait.dart';

Json? _loaded;
final emojiData = rootBundle
    .loadString('assets/reactions.json')
    .then((s) => _loaded = decodeObject(s));

class EmojiGrid extends StatefulWidget {
  const EmojiGrid(this.back, {super.key});
  final VoidCallback back;
  @override
  State<EmojiGrid> createState() => _EmojiGridState();
}

class _EmojiGridState extends State<EmojiGrid> {
  String query = '';
  @override
  Widget build(BuildContext context) {
    final w = context.words;
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * .78,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          gutter,
          gutter,
          gutter,
          MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          children: [
            Row(
              children: [
                FloatButton(w.back, const BackButtonIcon(), widget.back),
                const SizedBox(width: gap),
                Expanded(
                  child: TextField(
                    onChanged: (v) =>
                        setState(() => query = v.trim().toLowerCase()),
                    decoration: searchField(context, w.emojiSearch),
                  ),
                ),
              ],
            ),
            Expanded(
              child: FutureBuilder(
                future: emojiData,
                initialData: _loaded,
                builder: (context, snapshot) {
                  if (!snapshot.hasData) return const Wait();
                  final data = snapshot.data!;
                  final locale = Localizations.localeOf(context);
                  final groups = data
                      .list(
                        [
                          locale.toLanguageTag(),
                          ...data.keys.where(
                            (tag) => tag.startsWith(locale.languageCode),
                          ),
                          'en',
                        ].firstWhere(data.containsKey),
                      )
                      .cast<List<Object?>>();
                  final slivers = <Widget>[];
                  for (final group in groups) {
                    final rows = (group[1]! as List<Object?>)
                        .cast<List<Object?>>()
                        .where(
                          (e) =>
                              query.isEmpty ||
                              e.first == query ||
                              e.last.toString().toLowerCase().contains(query),
                        )
                        .toList();
                    if (rows.isEmpty) continue;
                    slivers.add(
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 20, bottom: gap),
                          child: Text(
                            group.first! as String,
                            style: context.type.bodySmall,
                          ),
                        ),
                      ),
                    );
                    slivers.add(
                      SliverGrid.builder(
                        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent:
                              MediaQuery.textScalerOf(context).scale(26) + 24,
                        ),
                        itemCount: rows.length,
                        itemBuilder: (context, i) {
                          final char = rows[i].first! as String;
                          return Semantics(
                            button: true,
                            label: rows[i].last! as String,
                            excludeSemantics: true,
                            child: InkWell(
                              onTap: () => Navigator.pop(context, char),
                              child: Center(
                                child: Text(
                                  char,
                                  style: const TextStyle(fontSize: emojiSize),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  }
                  if (slivers.isEmpty) return Center(child: Text(w.noMatch));
                  return CustomScrollView(slivers: slivers);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
