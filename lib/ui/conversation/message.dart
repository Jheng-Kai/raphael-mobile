import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../app/labels.dart';
import '../../app/theme.dart';
import '../../data/models/wire.dart';
import '../../data/repositories/phone_repository.dart';
import '../core/markdown.dart';
import 'conversation_model.dart';
import 'message_menu.dart';
import '../groups/open_thread.dart';
import '../side/side_page.dart';

class Message extends StatelessWidget {
  const Message(
    this.text, {
    super.key,
    this.mine = false,
    this.side = false,
    this.turn,
    this.messageKey = 'reply',
    this.quote = const {},
  });
  final String text;
  final Turn? turn;
  final String messageKey;
  final bool mine, side;
  final Json quote;

  List<Object?> get reactions => turn?.thread.group == true
      ? turn!.data.list('reactions')
      : turn?.data.object('reactions').list(messageKey) ?? const [];

  Future<void> _menu(BuildContext context) async {
    final model = context.read<ConversationModel>();
    final w = context.words;
    final value = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      barrierColor: dimBehind(context),
      backgroundColor: Colors.transparent,
      builder: (context) => Padding(
        padding: const EdgeInsets.all(8),
        child: Material(
          borderRadius: sheetCorners,
          color: sheetTheme(context).scaffoldBackgroundColor,
          clipBehavior: Clip.antiAlias,
          child: Theme(
            data: sheetTheme(context),
            child: MessageMenu(
              selected: reactions,
              canReply: !side,
              canAsk:
                  turn != null &&
                  !model.thread.group &&
                  model.thread.conversation != 0 &&
                  !model.repo.isTask(model.thread),
              canReact: turn != null && model.repo.online,
              canThread:
                  turn != null &&
                  model.thread.group &&
                  !model.inThread &&
                  (model.repo.online || turn!.data['reply_thread_id'] != null),
              canUnread:
                  turn != null &&
                  !model.repo.isTask(model.thread) &&
                  model.repo.online,
            ),
          ),
        ),
      ),
    );
    if (!context.mounted || value == null) return;
    if (value == 'side' || value == 'reply') {
      final sender = turn?.thread.group == true
          ? model.repo.member(turn!.data.number('member_id'))
          : model.member;
      final passage = {
        if (turn?.thread.group == true) 'message_id': turn!.id,
        'author': String.fromCharCodes(
          (mine ? w.you : w.nameOf(sender ?? model.member)).runes.take(256),
        ),
        'text': String.fromCharCodes(text.runes.take(20000)),
      };
      if (value == 'side') {
        await Navigator.push<void>(
          context,
          MaterialPageRoute(
            builder: (_) => SidePage(model.member, model.thread, passage),
          ),
        );
      } else {
        model.reply(passage);
      }
    } else if (value == 'thread') {
      await openThread(context, turn!);
    } else if (value == 'unread') {
      if (await model.perform(
            () => model.repo.unread(model.thread, turn!.id),
          ) &&
          context.mounted) {
        Navigator.maybePop(context);
      }
    } else if (value == 'copy') {
      await Clipboard.setData(ClipboardData(text: text));
    } else if (turn != null) {
      await model.react(turn!, messageKey, value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<ConversationModel>();
    final m = model.member;
    final related = turn == null || model.thread.group
        ? const <Json>[]
        : model.repo
              .chats(model.thread)
              .where(
                (c) =>
                    c.object('quote')['text'] == text &&
                    mine != context.words.wrote(m, c.object('quote')),
              );
    final style = context.type.bodyMedium?.copyWith(
      color: mine ? m.ink : context.colors.onSurface,
    );
    final bubble = Container(
      constraints: const BoxConstraints(maxWidth: messageWidth),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: ShapeDecoration(
        shape: const RoundedSuperellipseBorder(borderRadius: radius),
        color: mine ? m.fill : context.colors.surfaceContainer,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (quote.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(gap),
              margin: const EdgeInsets.only(bottom: gap),
              decoration: BoxDecoration(
                color: quoteBackground,
                borderRadius: quoteRadius,
              ),
              child: Text(
                [
                  quote.str('author'),
                  quote.str('text'),
                ].where((s) => s.isNotEmpty).join('\n'),
                style: style,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          if (mine) Text(text, style: style) else Markdown(text),
        ],
      ),
    );
    return Align(
      alignment: mine
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: GestureDetector(
          onLongPress: () => _menu(context),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: mine
                ? CrossAxisAlignment.end
                : CrossAxisAlignment.start,
            children: [
              bubble,
              for (final chat in related)
                TextButton(
                  onPressed: () => Navigator.push<void>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SidePage(
                        m,
                        model.thread,
                        chat.object('quote'),
                        chat: chat,
                      ),
                    ),
                  ),
                  child: Text(context.words.replies(chat)),
                ),
              if (reactions.isNotEmpty)
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  padding: const EdgeInsets.symmetric(
                    vertical: 2,
                    horizontal: 7,
                  ),
                  decoration: ShapeDecoration(
                    color: context.colors.surfaceContainer,
                    shape: pill,
                  ),
                  child: Text(reactions.join(' ')),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
