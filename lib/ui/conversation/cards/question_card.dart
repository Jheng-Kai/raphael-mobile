import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/lucide.dart';
import '../../../app/theme.dart';
import '../../../data/models/wire.dart';
import '../../../data/repositories/phone_repository.dart';
import '../conversation_model.dart';

class QuestionCard extends StatefulWidget {
  const QuestionCard(this.card, {super.key});
  final Json card;
  @override
  State<QuestionCard> createState() => _QuestionCardState();
}

class _QuestionCardState extends State<QuestionCard> {
  final chosen = <String>{};
  String other = '';
  List<String>? submitted;

  Future<void> submit(List<String> values) async {
    final q = widget.card;
    final ok = await context.read<ConversationModel>().answer(
      q,
      values.isEmpty
          ? null
          : q['multiple'] == true
          ? values
          : values.single,
    );
    if (ok && mounted && q['id'] == widget.card['id']) {
      setState(() => submitted = values);
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<ConversationModel>().repo;
    final q = widget.card, w = context.words;
    final options = q.list('options').whereType<String>().toList();
    final descriptions = q.list('descriptions');
    final multi = q['multiple'] == true;
    final enabled = repo.online && !repo.deciding(q.str('id'));
    final answers = [...chosen, if (other.trim().isNotEmpty) other.trim()];
    final valid =
        answers.isNotEmpty && answers.every((s) => s.runes.length <= 4000);
    final selected = q.object('result')['answer'];
    final result = selected is List<Object?>
        ? selected.whereType<String>().toList()
        : selected is String
        ? [selected]
        : submitted;
    final closed = q['state'] != 'asked' || result != null;
    final skipped = closed && (result == null || result.isEmpty);
    final rows = <Widget>[];
    Widget row(Widget child, {VoidCallback? tap}) => InkWell(
      onTap: tap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        alignment: AlignmentDirectional.centerStart,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: child,
      ),
    );
    if (result != null && result.isNotEmpty) {
      for (final value in result) {
        rows.add(
          row(
            Row(
              children: [
                Expanded(child: Text(value)),
                const Icon(Lucide.check, color: positive, size: 18),
              ],
            ),
          ),
        );
      }
    } else {
      for (final (i, option) in options.indexed) {
        rows.add(
          Semantics(
            selected: chosen.contains(option),
            button: true,
            child: row(
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: context.colors.surfaceContainer,
                      borderRadius: tagRadius,
                    ),
                    child: Text(
                      String.fromCharCode(65 + i),
                      style: context.type.bodySmall?.copyWith(
                        fontSize: timeSize,
                        color: context.colors.outline,
                      ),
                    ),
                  ),
                  const SizedBox(width: gap),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(option),
                        if (i < descriptions.length &&
                            descriptions[i] != null &&
                            descriptions[i] != '')
                          Text(
                            descriptions[i].toString(),
                            style: context.type.bodySmall,
                          ),
                      ],
                    ),
                  ),
                  if (chosen.contains(option))
                    const Icon(Lucide.check, color: positive, size: 18),
                ],
              ),
              tap: !enabled || closed
                  ? null
                  : () {
                      if (multi) {
                        setState(() {
                          if (!chosen.add(option)) chosen.remove(option);
                        });
                      } else {
                        submit([option]);
                      }
                    },
            ),
          ),
        );
      }
      if (!closed && q['free_text'] == true) {
        rows.add(
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: TextField(
              enabled: enabled,
              textInputAction: TextInputAction.send,
              decoration: InputDecoration(hintText: w.ownAnswer),
              onChanged: (v) => setState(() => other = v),
              onSubmitted: (_) {
                if (valid && enabled) submit(answers);
              },
            ),
          ),
        );
      }
      if (!closed && !multi && q['skip'] == true) {
        rows.add(
          row(
            Text(w.skip, style: context.type.bodySmall),
            tap: enabled ? () => submit([]) : null,
          ),
        );
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(q.str('question'), style: context.type.titleMedium),
        if (q.str('subtitle').isNotEmpty)
          Text(q.str('subtitle'), style: context.type.bodySmall),
        if (rows.isNotEmpty) ...[
          const SizedBox(height: 10),
          Opacity(
            opacity: skipped ? 0.5 : 1,
            child: Material(
              color: context.inset,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: choiceRadius,
                side: BorderSide(
                  color: context.colors.outlineVariant,
                  width: .5,
                ),
              ),
              child: Column(
                children: [
                  for (final (i, child) in rows.indexed) ...[
                    if (i > 0) const Divider(),
                    child,
                  ],
                ],
              ),
            ),
          ),
        ],
        if (skipped)
          Padding(
            padding: const EdgeInsets.only(top: gap),
            child: Text(w.skipped, style: context.type.bodySmall),
          ),
        if (multi && !closed)
          Padding(
            padding: const EdgeInsets.only(top: gap),
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Wrap(
                spacing: gap,
                children: [
                  if (q['skip'] == true)
                    TextButton(
                      onPressed: enabled ? () => submit([]) : null,
                      child: Text(w.skip),
                    ),
                  FilledButton(
                    key: const Key('answer'),
                    onPressed: enabled && valid ? () => submit(answers) : null,
                    child: Text(w.send),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
