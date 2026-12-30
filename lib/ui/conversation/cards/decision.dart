import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/theme.dart';
import '../../../data/models/wire.dart';
import '../../../data/repositories/phone_repository.dart';
import '../conversation_model.dart';

class Decision extends StatefulWidget {
  const Decision(this.card, {super.key});
  final Json card;
  @override
  State<Decision> createState() => _DecisionState();
}

class _DecisionState extends State<Decision> {
  Timer? timer;
  bool armed = false;
  bool? result;
  @override
  void initState() {
    super.initState();
    arm();
  }

  void arm() {
    armed = false;
    result = null;
    timer?.cancel();
    timer = Timer(
      const Duration(milliseconds: 600),
      () => setState(() => armed = true),
    );
  }

  @override
  void didUpdateWidget(Decision oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.card['digest'] != oldWidget.card['digest'] ||
        widget.card['state'] != oldWidget.card['state']) {
      arm();
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> decide(bool answer) async {
    final card = widget.card;
    final ok = await context.read<ConversationModel>().answer(card, answer);
    if (ok && mounted && widget.card['digest'] == card['digest']) {
      setState(() => result = answer);
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = context.words;
    final repo = context.watch<ConversationModel>().repo;
    final c = widget.card;
    final draft = c['state'] == 'draft';
    if (result != null || (!draft && c['state'] != 'pending')) {
      final state = result == null
          ? c.str('state')
          : result!
          ? (draft ? 'sent' : 'allowed')
          : (draft ? 'discarded' : 'denied');
      return Text(switch (state) {
        'allowed' => w.allowed,
        'denied' => w.cardsDenied,
        'sending' => w.sending,
        'sent' => w.sentTo(c.str('to')),
        'discarded' => w.draftDiscarded,
        _ => w.sendUnknown,
      });
    }
    final enabled =
        repo.online &&
        !repo.deciding(c.str('id')) &&
        c.str('digest').isNotEmpty;
    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: Wrap(
        spacing: gap,
        children: [
          TextButton(
            onPressed: enabled ? () => decide(false) : null,
            child: Text(draft ? w.discard : w.deny),
          ),
          FilledButton(
            key: ValueKey('approve-${c['id']}'),
            onPressed: enabled && armed ? () => decide(true) : null,
            child: Text(draft ? w.send : w.allow),
          ),
        ],
      ),
    );
  }
}
