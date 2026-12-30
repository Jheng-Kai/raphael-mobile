import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/lucide.dart';
import '../../app/theme.dart';
import '../../data/models/wire.dart';
import '../core/float_button.dart';
import '../core/connection_line.dart';
import '../core/search_field.dart';
import '../core/wait.dart';
import '../conversation/cards/file_card.dart';
import 'member_row.dart';
import 'search_model.dart';

class Search extends StatelessWidget {
  const Search({super.key});

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (context) => SearchModel(context.read()),
    child: Consumer<SearchModel>(
      builder: (context, model, _) {
        final w = context.words;
        final labels = {
          SearchFilter.all: w.all,
          SearchFilter.messages: w.messages,
          SearchFilter.members: w.people,
          SearchFilter.groups: w.approvalGroups,
          SearchFilter.files: w.files,
          SearchFilter.routines: w.membersRoutines,
        };
        final results = model.results.toList();
        Widget row(Hit hit) {
          final item = hit.resource, member = hit.member;
          if (hit.kind == SearchFilter.files) {
            return ListTile(
              title: FileCard({
                ...item!,
                'member_id': member.id,
              }, query: model.query),
              trailing: Text(w.files, style: context.type.bodySmall),
            );
          }
          final detail =
              hit.turn?.searchable.trim().replaceAll(RegExp(r'\s+'), ' ') ??
              item?.str('prompt') ??
              (member.title.isEmpty ? null : member.title);
          return MemberRow(
            member,
            () => Navigator.pop(context, hit),
            query: model.query,
            kind: labels[hit.kind],
            preview: detail,
            title: item?.str('title'),
          );
        }

        return Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(gutter),
                  child: Row(
                    children: [
                      FloatButton(
                        w.close,
                        const Icon(Lucide.close),
                        () => Navigator.maybePop(context),
                      ),
                      const SizedBox(width: gap),
                      Expanded(
                        child: TextField(
                          key: const Key('search-field'),
                          controller: model.field,
                          autofocus: true,
                          onChanged: model.search,
                          textInputAction: TextInputAction.search,
                          style: context.type.bodyMedium,
                          decoration: searchField(context, w.search).copyWith(
                            suffixIconConstraints:
                                const BoxConstraints.tightFor(
                                  width: 44,
                                  height: 44,
                                ),
                            suffixIcon: model.query.isEmpty
                                ? null
                                : IconButton(
                                    tooltip: MaterialLocalizations.of(context)
                                        .clearButtonTooltip,
                                    icon: const Icon(Lucide.clear, size: 17),
                                    onPressed: () {
                                      model.field.clear();
                                      model.search('');
                                    },
                                  ),
                          ),
                        ),
                      ),
                      const SizedBox(width: gap),
                      PopupMenuButton<SearchFilter>(
                        tooltip: w.filter,
                        clipBehavior: Clip.antiAlias,
                        constraints: const BoxConstraints.tightFor(width: 250),
                        onSelected: model.choose,
                        itemBuilder: (_) => [
                          for (final MapEntry(key: value, value: label)
                              in labels.entries)
                            CheckedPopupMenuItem(
                              value: value,
                              checked: model.filter == value,
                              child: Text(
                                label,
                                style: context.type.bodyMedium,
                              ),
                            ),
                        ],
                        child: DecoratedBox(
                          decoration: ShapeDecoration(
                            shape: pill,
                            color: model.filter == SearchFilter.all
                                ? context.colors.surfaceContainer
                                : context.colors.onSurface,
                            shadows: shadow,
                          ),
                          child: SizedBox.square(
                            dimension: 44,
                            child: Icon(
                              Lucide.filter,
                              color: model.filter == SearchFilter.all
                                  ? null
                                  : context.colors.surface,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const ConnectionLine(),
                if (model.query.isNotEmpty && results.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(gutter),
                    child: model.loading
                        ? const Wait()
                        : Text(w.noMatch, style: context.type.bodySmall),
                  ),
                Expanded(
                  child: ListView.builder(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    itemCount: results.length,
                    itemBuilder: (_, i) => row(results[i]),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
