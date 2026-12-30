import 'dart:async';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/widgets.dart';
import 'package:image_picker/image_picker.dart';

import '../../data/models/wire.dart';
import '../../data/repositories/phone_repository.dart';
import '../core/screen_model.dart';
import 'mention_input.dart';
import '../../data/services/microphone.dart';

part 'voice.dart';

class ConversationModel extends ScreenModel {
  ConversationModel(
    super.repo,
    this.original, {
    this.focus,
    Thread? replies,
    Microphone? microphone,
  }) : _mic = microphone,
       _thread = replies ?? focus?.thread ?? original.thread {
    firstUnread = repo.unreadAt(original, thread);
    final draft = repo.drafts[thread.key] ?? {};
    input.text = draft.str('text');
    quote = draft.object('quote');
    attachments.addAll(draft.rows('attachments'));
    input.addListener(_draft);
    repo.enter(thread, around: focus?.id, firstUnread: firstUnread);
    if (!repo.isTask(thread)) repo.loadSides(thread);
    _seen = turns;
    scroll.addListener(_scroll);
  }
  ConversationModel.forCard(super.repo, this.original)
    : _thread = original.thread,
      _inView = false;
  bool _inView = true;
  final Member original;
  Microphone? _mic;
  StreamSubscription<Uint8List>? _samples;
  StreamSubscription<void>? _interruptions;
  Dictation? _capture;
  Timer? _timer;
  bool recording = false, _finishing = false;
  int seconds = 0;
  String? problem;
  bool get voiceActive => _capture != null || recording;
  Turn? focus;
  int? firstUnread;
  bool get inThread => thread.group && repo.parents[thread] != null;
  bool startsNew(Turn t) => t.id == firstUnread;
  Thread _thread;
  Thread get thread => _thread = repo.resolved(_thread);
  final input = MentionInput();
  final scroll = ScrollController();
  final attachments = <Json>[];
  Json quote = {};
  bool saving = false;
  int unread = 0;
  bool _away = false;
  List<Turn> _seen = const [];
  Member get member => repo.isTask(thread)
      ? original
      : thread.group
      ? repo.room(-thread.member) ?? original
      : repo.members.where((m) => m.id == original.id).firstOrNull ?? original;
  List<Turn> get turns => repo.history[thread] ?? [];
  List<Turn> get visible {
    final index = focus == null
        ? -1
        : turns.indexWhere((t) => t.id == focus!.id);
    return index < 0 ? turns : turns.sublist(0, index + 1);
  }

  void latest() {
    if (focus == null) return;
    focus = null;
    unread = 0;
    repo.enter(thread);
    notifyListeners();
  }

  void leave() {
    _inView = false;
    if (repo.viewing == thread) repo.viewing = null;
  }

  void resume() {
    _inView = true;
    repo.enter(thread, around: focus?.id);
  }

  List<Json> get extra => repo.extra(thread);
  List<Json> get pending => repo.queue.values
      .where(
        (q) => !q.containsKey('question') && repo.resolved(q.thread) == thread,
      )
      .toList();
  Turn? get active => turns.where((t) => t.active).lastOrNull;
  Json get step => active?.step ?? member.data;
  bool get working =>
      repo.running.contains(thread) || member.busy || active != null;
  bool get ready => input.text.trim().isNotEmpty || attachments.isNotEmpty;
  bool get loading => !repo.history.containsKey(thread) && repo.online;
  bool get away => scroll.hasClients && scroll.offset > 48;

  int _messages(Turn turn) =>
      turn.messages
          .where((m) => m['kind'] == 'reply' || m['kind'] == 'media')
          .length +
      (turn.text.isNotEmpty && !turn.messages.any((m) => m['kind'] == 'reply')
          ? 1
          : 0);

  @override
  void refresh() {
    _connectionChanged();
    final next = turns;
    if (!identical(next, _seen) && _seen.isNotEmpty && next.isNotEmpty) {
      final previous = _seen.last;
      var added = 0;
      for (final t in next.reversed) {
        if (t.id < previous.id) break;
        if (t.id == previous.id) {
          added += _messages(t) - _messages(previous);
          break;
        }
        added += _messages(t) + (t.question.isEmpty ? 0 : 1);
      }
      if (added > 0 && away) {
        firstUnread ??= next
            .where(
              (t) =>
                  t.id > previous.id &&
                  (!thread.group || t.data['member_id'] != null),
            )
            .firstOrNull
            ?.id;
        unread += added;
        final extent = scroll.position.maxScrollExtent;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!closed && away) {
            final delta = scroll.position.maxScrollExtent - extent;
            if (delta > 0) scroll.jumpTo(scroll.offset + delta);
          }
        });
      }
    }
    _seen = next;
    super.refresh();
  }

  void _scroll() {
    if (_away != away) {
      _away = away;
      if (!away) unread = 0;
      notifyListeners();
    }
    if (scroll.position.atEdge && scroll.offset > 0) repo.older(thread);
  }

  Json get content => {
    'text': input.text,
    if (quote.isNotEmpty) 'quote': quote,
    if (attachments.isNotEmpty) 'attachments': [...attachments],
  };
  void _draft() {
    if (saving) return;
    unawaited(repo.draft(thread, content));
    notifyListeners();
  }

  void reply(Json value) {
    quote = value;
    _draft();
  }

  void remove(Json file) {
    attachments.remove(file);
    unawaited(repo.discard(file));
    _draft();
  }

  Future<void> attach(ImageSource? source) async {
    try {
      final file = source == null
          ? await openFile()
          : await ImagePicker().pickImage(
              source: source,
              requestFullMetadata: false,
            );
      if (file == null || closed) return;
      final item = await repo.stage(file);
      if (closed) {
        await repo.discard(item);
        return;
      }
      attachments.add(item);
      problem = null;
      _draft();
    } on Exception catch (e) {
      _fail(e);
    }
  }

  void _show() => super.refresh();

  void _fail(Object error) {
    problem = error is LinkError ? error.code : 'failed';
    _show();
  }

  Future<void> send() async {
    if (!ready || saving) return;
    saving = true;
    problem = null;
    final sent = input.text;
    try {
      await repo.send(thread, content);
      if (closed) return;
      if (input.text == sent) input.clear();
      quote = {};
      attachments.clear();
      haptic();
      latest();
      if (scroll.hasClients) scroll.jumpTo(0);
    } on Exception catch (e) {
      _fail(e);
    } finally {
      saving = false;
      if (!closed && input.text != sent && input.text.isNotEmpty) _draft();
      _show();
    }
  }

  Future<void> react(Turn turn, String key, String emoji) async {
    if (await perform(() => repo.react(turn, key, emoji))) haptic();
  }

  Future<void> stop() => perform(() async {
    if (thread.group) {
      await repo.stopRoom(thread);
    } else if (active case final turn?) {
      await repo.stop(turn);
    }
  });

  Future<bool> answer(Json card, Object? value) async {
    final ok = await repo.answer(card, value);
    if (ok) haptic();
    return ok;
  }

  @override
  void dispose() {
    closed = true;
    unawaited(
      cancelVoice().whenComplete(() async {
        await _mic?.dispose();
      }),
    );
    if (_inView) leave();
    scroll.dispose();
    input.dispose();
    super.dispose();
  }
}
