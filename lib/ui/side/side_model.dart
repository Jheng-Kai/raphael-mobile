import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../data/models/wire.dart';
import '../../data/repositories/phone_repository.dart';
import '../core/screen_model.dart';

class SideModel extends ScreenModel {
  SideModel(super.repo, this.thread, this.chat, this.quote) {
    final current = chat.str('chat_id');
    request = repo.newRequest();
    final pending = repo.queue.values
        .where(
          (q) =>
              q.thread == thread &&
              q.containsKey('question') &&
              q.str('chat_id') == current &&
              (current.isNotEmpty ||
                  q.object('quote')['text'] == quote['text']),
        )
        .firstOrNull;
    if (pending != null) request = pending.str('request_id');
    repo.openSide = (thread: thread, id: current, request: request);
    if (current.isNotEmpty) repo.loadSides(thread, chat: current);
    input.text =
        repo.sides[thread.key]
            ?.object('drafts')
            .object(SideChats.draftKey(current, quote))
            .str('text') ??
        '';
    input.addListener(_draft);
  }
  final Thread thread;
  final Json chat, quote;
  late String request;
  final input = TextEditingController();
  String get id => repo.openSide?.id ?? chat.str('chat_id');
  List<Json> get messages => repo.replies(thread, id);
  List<Json> get pending => repo.queue.values
      .where(
        (q) =>
            q.thread == thread &&
            q.containsKey('question') &&
            (q['request_id'] == request || id.isNotEmpty && q['chat_id'] == id),
      )
      .toList();
  bool get tooLong => input.text.runes.length > SideChats.maxQuestion;
  bool get canSend =>
      !tooLong &&
      !busy &&
      input.text.trim().isNotEmpty &&
      (id.isNotEmpty || pending.isEmpty);
  void _draft() {
    if (!busy) {
      unawaited(
        repo.sideDraft(thread, SideChats.draftKey(id, quote), {
          'text': input.text,
          'quote': quote,
        }),
      );
    }
    refresh();
  }

  Future<void> send() async {
    if (!canSend) return;
    busy = true;
    failed = false;
    final text = input.text;
    final key = id.isEmpty ? request : repo.newRequest();
    refresh();
    try {
      await repo.askSide(thread, key, id, quote, text);
      if (repo.openSide?.request != request) return;
      if (input.text == text) input.clear();
      haptic();
    } on Exception {
      failed = true;
    } finally {
      busy = false;
      refresh();
    }
  }

  @override
  void dispose() {
    if (repo.openSide?.request == request) repo.openSide = null;
    input.dispose();
    super.dispose();
  }
}
