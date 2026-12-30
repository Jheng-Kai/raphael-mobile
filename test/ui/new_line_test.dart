import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raphael_mobile/app/theme.dart';
import 'package:raphael_mobile/data/models/wire.dart';
import 'package:raphael_mobile/data/repositories/phone_repository.dart';
import 'package:raphael_mobile/ui/conversation/conversation.dart';
import 'package:raphael_mobile/ui/conversation/conversation_model.dart';
import 'package:raphael_mobile/ui/conversation/new_line.dart';

import '../fake_link.dart';
import 'phone_app.dart';

void main() {
  setUpAll(loadArtwork);
  Turn turn(int id, Json data) => Turn({
    'id': id,
    'created_at_ms': 1900000000000,
    'status': 'done',
    ...data,
  });

  testWidgets('the new line follows the words of the owner in a turn', (
    tester,
  ) async {
    final repo = PhoneRepository(FakeLink(), MemoryCache());
    final person = Member({
      ...fixture('members.list').object('result').rows('members').first,
      'activity': 'idle',
    });
    repo.members = [person];
    repo.history[person.thread] = [
      turn(90, {...person.thread.params, 'question': 'Early', 'text': 'Yes'}),
      turn(91, {...person.thread.params, 'question': 'When?', 'text': 'Noon'}),
    ];
    await tester.pumpWidget(phoneApp(repo, Conversation(person)));
    await tester.pumpAndSettle();
    double top(Finder found) => tester.getTopLeft(found).dy;
    final line = top(find.byType(NewLine));
    expect(line, greaterThan(top(find.text('When?'))));
    expect(line, lessThan(top(find.text('Noon'))));
    await tester.pumpWidget(const SizedBox.shrink());
    repo.dispose();
    await tester.pump();
  });

  testWidgets('a group starts its new line at the words of a member', (
    tester,
  ) async {
    final repo = PhoneRepository(FakeLink(), MemoryCache());
    final room = Room({
      ...fixture('rooms.list').object('result').rows('rooms').single,
      'unread': false,
    });
    repo.rooms = [room];
    Turn post(int id, int? member) =>
        turn(id, {'room_id': 5, 'thread_id': 8, 'member_id': member});
    repo.history[room.thread] = [post(70, 7)];
    final model = ConversationModel(repo, room);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: ListView(
          controller: model.scroll,
          children: const [SizedBox(height: 4000)],
        ),
      ),
    );
    model.scroll.jumpTo(100);
    repo.history[room.thread] = [
      post(70, 7),
      turn(71, {'room_id': 5, 'thread_id': 8, 'member_id': null, 'text': 'Me'}),
      turn(72, {'room_id': 5, 'thread_id': 8, 'member_id': 7, 'text': 'Ada'}),
    ];
    model.refresh();
    expect(model.firstUnread, 72);
    await tester.pumpWidget(const SizedBox.shrink());
    model.dispose();
    repo.dispose();
    await tester.pump();
  });
}
