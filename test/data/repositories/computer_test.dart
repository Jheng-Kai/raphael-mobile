import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:raphael_mobile/data/models/wire.dart';
import 'package:raphael_mobile/data/repositories/phone_repository.dart';

import '../../fake_link.dart';

void main() {
  test('the computer button follows the selected conversation without opening a viewer', () {
    final link = FakeLink(),
        repo = PhoneRepository(link, MemoryCache())
          ..state = LinkState.connected;
    repo.conversations[7] = fixture('conversations.list')
        .object('result')
        .rows('conversations');
    expect(repo.canWatch((member: 7, conversation: 42)), isTrue);
    expect(repo.canWatch((member: 7, conversation: 41)), isFalse);
    expect(repo.canWatch((member: 8, conversation: 42)), isFalse);
    repo.state = LinkState.offline;
    expect(repo.canWatch((member: 7, conversation: 42)), isFalse);
    expect(link.calls, isEmpty);
    repo.dispose();
  });

  test(
    'moves merge between actions and closing returns the keyboard lease',
    () async {
      final link = FakeLink(),
          repo = PhoneRepository(link, MemoryCache())
            ..state = LinkState.connected;
      addTearDown(repo.dispose);
      final view = Computer(
        repo,
        fixture('viewer.open').object('params').thread,
      );
      final gate = Completer<void>();
      link.intercept = (method, p) async {
        if (method == 'viewer.input' && !gate.isCompleted) await gate.future;
        return null;
      };
      await view.open();
      await view.send({'kind': 'move'});
      expect(link.calls.length, 1);
      await view.control(true);
      final move = fixture('viewer.input').object('params');
      final click = fixture('viewer.input')
          .rows('examples')[2]
          .object('params');
      final key = fixture('viewer.input').rows('examples')[4].object('params');
      final pending = [
        for (final event in [
          move,
          {...move, 'x': 2},
          {...move, 'x': 3},
          click,
          key,
          {...move, 'x': 4},
          {...move, 'x': 5},
        ])
          view.send(event),
      ];
      gate.complete();
      await Future.wait(pending);
      expect(
        link.calls.where((c) => c.$1 == 'viewer.input').map((c) => c.$2['x']),
        [128, 3, 128, null, 5],
      );
      await view.close();
      expect(link.calls.last.$1, 'viewer.close');
      expect(link.calls[link.calls.length - 2].$2['held'], false);
    },
  );
  test('only newer frames of the open target are accepted', () async {
    final link = FakeLink(),
        repo = PhoneRepository(link, MemoryCache())
          ..state = LinkState.connected;
    addTearDown(repo.dispose);
    final view = Computer(repo, fixture('viewer.open').object('params').thread);
    await view.open();
    final sample = fixture('viewer.open').object('stream').object('frame');
    final h = sample.object('header');
    for (final seq in [3, 2, 4, 5]) {
      link.frames.add((
        header: {
          ...h,
          'kind': 'desktop',
          'seq': seq,
          if (seq == 4) 'version': 2,
        },
        bytes: Uint8List.fromList(sample.list('bytes').cast<int>()),
      ));
    }
    expect((await view.next())!.header['seq'], 3);
    expect((await view.next())!.header['seq'], 5);
    await view.close();
  });
}
