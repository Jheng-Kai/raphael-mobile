import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/lucide.dart';
import '../../app/labels.dart';
import '../../app/theme.dart';
import '../../data/models/wire.dart';
import '../../data/repositories/phone_repository.dart';
import '../core/face.dart';
import '../core/float_button.dart';
import '../core/wait.dart';
import '../groups/group_message.dart';
import 'cards/card_view.dart';
import 'composer.dart';
import 'conversation_model.dart';
import 'in_view.dart';
import 'thread_bar.dart';
import 'new_line.dart';
import 'turn_view.dart';
import 'unsent.dart';

class Conversation extends StatelessWidget {
  const Conversation(this.member, {super.key, this.focus, this.replies});
  final Thread? replies;
  final Member member;
  final Turn? focus;

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (context) => ConversationModel(
      context.read(),
      member,
      focus: focus,
      replies: replies,
    ),
    child: InView(
      child: Consumer<ConversationModel>(
        builder: (context, m, _) {
          final w = context.words;
          if (!m.repo.available(m.thread)) {
            return Scaffold(
              appBar: AppBar(),
              body: Center(child: Text(w.openOnComputer)),
            );
          }
          final turns = [?m.repo.parents[m.thread], ...m.visible];
          final tail = [
            for (final card in m.extra)
              CardView(card, key: ValueKey(card['id'])),
            for (final item in m.pending) Unsent(item),
            if (m.working)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Row(
                  children: [
                    Face(m.member, size: 30, moving: true),
                    const SizedBox(width: gap),
                    Flexible(
                      child: Text(
                        w.describe(m.step, step: true),
                        style: context.type.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
          ];
          final top =
              MediaQuery.paddingOf(context).top +
              62 +
              (m.repo.online
                  ? 0
                  : MediaQuery.textScalerOf(context).scale(15) * 1.4 + 8);
          return Scaffold(
            body: SafeArea(
              top: false,
              child: Column(
                children: [
                  Expanded(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (m.loading && tail.isEmpty) const Wait(),
                        if (!m.loading && turns.isEmpty && tail.isEmpty)
                          Center(
                            child: Text(
                              w.emptyMessages,
                              style: context.type.bodySmall,
                            ),
                          ),
                        ListView.builder(
                          controller: m.scroll,
                          reverse: true,
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: EdgeInsets.fromLTRB(gutter, top, gutter, 14),
                          itemCount: turns.length + tail.length,
                          itemBuilder: (context, i) {
                            if (i < tail.length) {
                              return tail[tail.length - 1 - i];
                            }
                            final index = turns.length - 1 - i + tail.length;
                            final turn = turns[index];
                            final time =
                                index == 0 ||
                                turn.created - turns[index - 1].created >
                                    300000;
                            return Column(
                              key: ValueKey(turn.id),
                              children: [
                                if (m.thread.group) ...[
                                  if (m.startsNew(turn)) const NewLine(),
                                  GroupMessage(turn, time: time),
                                ] else
                                  TurnView(
                                    turn,
                                    time: time,
                                    unread: m.startsNew(turn),
                                  ),
                              ],
                            );
                          },
                        ),
                        const Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          child: ThreadBar(),
                        ),
                        Positioned(
                          bottom: 0,
                          left: 0,
                          right: 0,
                          height: 14,
                          child: IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                  colors: [
                                    context.colors.surface,
                                    context.colors.surface.withValues(alpha: 0),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (m.away || m.focus != null)
                          PositionedDirectional(
                            bottom: 6,
                            end: 20,
                            child: Badge.count(
                              count: m.unread,
                              isLabelVisible: m.unread > 0,
                              backgroundColor: m.member.fill,
                              textColor: m.member.ink,
                              child: FloatButton(
                                m.unread == 0
                                    ? w.latest
                                    : w.newMessages(m.unread.toString()),
                                const Icon(Lucide.down),
                                () {
                                  m.latest();
                                  if (MediaQuery.disableAnimationsOf(context)) {
                                    m.scroll.jumpTo(0);
                                  } else {
                                    m.scroll.animateTo(
                                      0,
                                      duration: const Duration(
                                        milliseconds: 260,
                                      ),
                                      curve: Curves.easeOut,
                                    );
                                  }
                                },
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Composer(m),
                ],
              ),
            ),
          );
        },
      ),
    ),
  );
}
