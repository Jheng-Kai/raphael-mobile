import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:raphael_mobile/data/models/wire.dart';

import '../../fake_link.dart';

void main() {
  test('phone models read every shared example', () {
    for (final file in Directory(
      'rust/link/contract',
    ).listSync().whereType<File>()) {
      final name = file.uri.pathSegments.last.split('.json').first;
      if (name == 'events') {
        expect(
          samples(name).map(Change.new).map((e) => e.method),
          contains('resync'),
        );
      } else if (name == 'errors') {
        expect(
          samples(name).map((e) => LinkError(e.str('Err')).code),
          contains('unauthorized'),
        );
      } else {
        final sample = fixture(name);
        expect(sample['method'], name);
        for (final exchange in [sample, ...sample.rows('examples')]) {
          final result = exchange.object('result');
          expect(exchange['params'], isA<Json>());
          switch (name) {
            case 'members.list':
              expect(Member.read(result).first.thread.conversation, 42);
            case 'agent.history.list':
              final thread = exchange.object('params').thread;
              final turn = Turn.read(result).first;
              expect(turn.id, thread.member == 0 ? 102 : 91);
              expect(turn.thread, thread);
            case 'attachments.get':
              expect(result.str('data'), isNotEmpty);
            case 'agent_ask_text':
              final first =
                  exchange.object('params')['conversation_id'] == null;
              expect(result.number('turn_id'), first ? 93 : 91);
              expect(result.number('conversation_id'), first ? 43 : 42);
            case 'background.waiting.list':
              expect(result.rows('waiting'), isNotEmpty);
            case 'conversations.list':
              expect(result.rows('conversations').first.number('id'), 42);
            default:
              expect(exchange.containsKey('result'), isTrue);
          }
        }
      }
    }
  });
}
