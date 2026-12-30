import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/labels.dart';
import '../../app/theme.dart';
import '../../data/models/wire.dart';
import '../../data/repositories/phone_repository.dart';
import '../conversation/cards/file_card.dart';
import '../conversation/cards/card_view.dart';
import '../conversation/conversation_model.dart';
import '../conversation/message.dart';
import '../conversation/send_button.dart';
import '../conversation/unsent.dart';
import '../core/connection_line.dart';
import '../core/sheet_bar.dart';
import '../core/wait.dart';
import 'side_model.dart';

class SidePage extends StatelessWidget {
  const SidePage(
    this.person,
    this.thread,
    this.quote, {
    this.chat = const {},
    super.key,
  });
  final Member person;
  final Thread thread;
  final Json quote, chat;
  @override
  Widget build(BuildContext context) => MultiProvider(
    providers: [
      ChangeNotifierProvider(
        create: (context) => ConversationModel.forCard(context.read(), person),
      ),
      ChangeNotifierProvider(
        create: (context) => SideModel(context.read(), thread, chat, quote),
      ),
    ],
    child: Consumer<SideModel>(
      builder: (context, m, _) {
        final w = context.words;
        final items = <Widget>[
          if (quote.isNotEmpty)
            Semantics(
              label: quote.str('author'),
              child: Message(
                quote.str('text'),
                mine: !w.wrote(person, quote),
                side: true,
              ),
            ),
          for (final row in m.messages) ...[
            if (row.str('question').isNotEmpty)
              Message(row.str('question'), mine: true, side: true),
            for (final file in row.rows('attachments')) FileCard(file),
            if (row['open_computer'] == true)
              CardView(row)
            else if (row.str('answer').isNotEmpty)
              Message(row.str('answer'), side: true),
          ],
          if (m.id.isNotEmpty && m.messages.isEmpty && m.pending.isEmpty)
            m.repo.online &&
                    m.repo.sides[thread.key]?.object('replies')[m.id] == null
                ? const Wait()
                : Center(child: Text(w.emptyMessages)),
          for (final q in m.pending) Unsent(q, side: true),
        ];
        return Scaffold(
          extendBodyBehindAppBar: true,
          appBar: sheetBar(context, w.sideChat, back: true),
          body: SafeArea(
            top: false,
            child: Column(
              children: [
                Expanded(
                  child: Builder(
                    builder: (context) => ListView(
                      reverse: true,
                      padding:
                          const EdgeInsets.all(gutter) +
                          MediaQuery.paddingOf(context),
                      children: items.reversed.toList(),
                    ),
                  ),
                ),
                const ConnectionLine(),
                if (m.tooLong)
                  Text(w.tooLarge)
                else if (m.failed)
                  Text(w.runError),
                if (m.repo.available(thread))
                  Padding(
                    padding: const EdgeInsets.all(gutter),
                    child: Material(
                      color: context.colors.surfaceContainerLowest,
                      borderRadius: fieldRadius,
                      elevation: 5,
                      shadowColor: context.colors.shadow.withValues(alpha: .20),
                      child: Row(
                        children: [
                          const SizedBox(width: gutter),
                          Expanded(
                            child: TextField(
                              key: const Key('side-input'),
                              controller: m.input,
                              maxLines: 4,
                              minLines: 1,
                              readOnly: m.busy,
                              decoration: InputDecoration(
                                hintText: w.ask(w.nameOf(person)),
                              ),
                            ),
                          ),
                          if (m.input.text.trim().isNotEmpty)
                            SendButton(m.canSend ? m.send : null),
                          const SizedBox(width: gap),
                        ],
                      ),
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
