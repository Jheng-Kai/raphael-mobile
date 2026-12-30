import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:raphael_mobile/data/models/wire.dart';
import 'package:raphael_mobile/data/repositories/phone_repository.dart';
import 'package:raphael_mobile/data/services/microphone.dart';
import 'package:raphael_mobile/ui/conversation/conversation_model.dart';

import '../fake_link.dart';

class Samples implements Microphone {
  final data = StreamController<Uint8List>(sync: true);
  final calls = StreamController<void>(sync: true);
  int stops = 0, cancels = 0;
  @override
  Stream<void> get interruptions => calls.stream;
  @override
  Never get recorder => throw StateError('unexpected');
  @override
  Future<bool> permission() async => true;
  @override
  Future<Stream<Uint8List>> start() async => data.stream;
  @override
  Future<void> stop() async {
    stops++;
    await data.close();
  }

  @override
  Future<void> cancel() async {
    cancels++;
  }

  @override
  Future<void> dispose() => calls.close();
}

void main() {
  for (final (reason, name) in [
    ('background', 'leaving the foreground transcribes captured speech'),
    ('disconnect', 'dictation resumes when the connection drops during finish'),
    (
      'interrupt',
      'a microphone interruption ends the recording and transcribes it',
    ),
    ('limit', 'a recording at its limit is transcribed'),
  ]) {
    final disconnect = reason == 'disconnect';
    test(name, () async {
      final link = FakeLink(), mic = Samples();
      final repo = PhoneRepository(link, MemoryCache())
        ..paired = true
        ..state = LinkState.connected;
      final sample = fixture('voice.transcribe'),
          rows = sample.rows('examples');
      final model = ConversationModel(
        repo,
        Member({'id': 7, 'main_conversation_id': 42}),
        microphone: mic,
      );
      addTearDown(() {
        model.dispose();
        repo.dispose();
      });
      var drop = disconnect;
      link.intercept = (method, p) async {
        if (method != 'voice.transcribe') return null;
        if (p['action'] == 'finish' && drop) {
          drop = false;
          repo.state = LinkState.offline;
          repo.changed();
          throw const LinkError('offline');
        }
        return switch (p['action']) {
          'begin' => sample.object('result'),
          'status' => rows[5].object('result'),
          'append' when reason == 'limit' => {
            'offset': p.number('offset') + base64Decode(p.str('data')).length,
          },
          _ =>
            rows
                .firstWhere((r) => r.object('params')['action'] == p['action'])
                .object('result'),
        };
      };
      await model.dictate();
      mic.data.add(
        reason == 'limit'
            ? Uint8List(Dictation.limit + 2)
            : Uint8List.fromList([0, 0, 1, 0, 3, 0]),
      );
      if (disconnect) {
        await model.finishVoice();
        expect(model.voiceActive, isTrue);
        repo.state = LinkState.connected;
        repo.changed();
      } else {
        if (reason == 'interrupt') {
          mic.calls.add(null);
        } else if (reason == 'background') {
          repo.visibility(false);
        }
        expect(mic.stops, 1);
      }
      await until(() => !model.voiceActive);
      expect(model.input.text, rows[1].object('result')['text']);
      expect(mic.cancels, 0);
      expect(repo.queue, isEmpty);
      expect(repo.available(model.thread), isTrue);
      expect(repo.drafts[model.thread.key]?['text'], model.input.text);
      if (disconnect) {
        expect(link.calls.where((c) => c.$2['action'] == 'append').length, 2);
      }
    });
  }
}
