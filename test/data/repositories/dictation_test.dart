import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:raphael_mobile/data/models/wire.dart';
import 'package:raphael_mobile/data/repositories/phone_repository.dart';

import '../../fake_link.dart';

void main() {
  final sample = fixture('voice.transcribe'),
      examples = sample.rows('examples');
  for (final restart in [true, false]) {
    test(
      'voice keeps complete samples and resumes with restart $restart',
      () async {
        final link = FakeLink(),
            repo = PhoneRepository(link, MemoryCache())
              ..state = LinkState.connected;
        link.intercept = (method, p) async {
          expect(method, sample['method']);
          if (p['action'] == 'begin') {
            expect(p, sample['params']);
            return sample.object('result');
          }
          final row = p['action'] == 'status'
              ? examples[restart ? 5 : 4]
              : examples.firstWhere(
                  (v) => v.object('params')['action'] == p['action'],
                );
          expect(p, row['params']);
          return row.object('result');
        };
        final voice = Dictation(repo);
        await voice.begin();
        voice.add(Uint8List.fromList([0, 0, 1]));
        voice.add(Uint8List.fromList([0, 3, 0]));
        await voice.flush();
        voice.disconnected();
        expect(await voice.finish(), examples[1].object('result')['text']);
        expect(
          link.calls.where((c) => c.$2['action'] == 'append').length,
          restart ? 2 : 1,
        );
        expect(voice.length, 0);
        repo.dispose();
      },
    );
  }
  test(
    'offline voice never begins and cancellation releases buffered bytes',
    () async {
      final link = FakeLink(), repo = PhoneRepository(link, MemoryCache());
      final voice = Dictation(repo);
      await expectLater(voice.begin(), throwsA(isA<LinkError>()));
      expect(link.calls, isEmpty);
      repo.state = LinkState.connected;
      link.intercept = (method, p) async => examples[3].object('result');
      await expectLater(
        voice.begin(),
        throwsA(isA<LinkError>().having((e) => e.code, 'reason', 'models.001')),
      );
      link.intercept = null;
      await voice.begin();
      voice.add(Uint8List(6));
      await voice.cancel();
      expect(voice.length, 0);
      expect(link.calls.last.$2, examples[2]['params']);
      repo.dispose();
    },
  );
}
