import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/wire.dart';
import '../../data/repositories/phone_repository.dart';
import '../conversation/conversation.dart';
import '../conversation/conversation_model.dart';

Future<void> openThread(BuildContext context, Turn turn) async {
  final m = context.read<ConversationModel>();
  final id = turn.data.number('reply_thread_id');
  Thread? thread;
  if (id > 0) {
    thread = (member: m.thread.member, conversation: id);
  } else {
    await m.perform(() async {
      thread = await m.repo.threadFor(turn);
    });
  }
  if (thread == null || !context.mounted) return;
  await Navigator.push<void>(
    context,
    MaterialPageRoute(builder: (_) => Conversation(m.member, replies: thread)),
  );
}
