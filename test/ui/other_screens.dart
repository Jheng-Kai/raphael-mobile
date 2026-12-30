import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:raphael_mobile/data/models/wire.dart';
import 'package:raphael_mobile/data/repositories/phone_repository.dart';
import 'package:raphael_mobile/l10n/app_localizations.dart';
import 'package:raphael_mobile/ui/conversation/conversation.dart';
import 'package:raphael_mobile/ui/conversation/conversation_model.dart';
import 'package:raphael_mobile/ui/conversation/mentions.dart';
import 'package:raphael_mobile/ui/conversation/message.dart';
import 'package:raphael_mobile/ui/conversation/new_line.dart';
import 'package:raphael_mobile/ui/core/sheet_bar.dart';
import 'package:raphael_mobile/ui/core/wait.dart';
import 'package:raphael_mobile/ui/files/file_preview.dart';
import 'package:raphael_mobile/ui/groups/group_editor.dart';
import 'package:raphael_mobile/ui/groups/group_page.dart';
import 'package:raphael_mobile/ui/members/home.dart';
import 'package:raphael_mobile/ui/members/instructions.dart';
import 'package:raphael_mobile/ui/members/member_section.dart';
import 'package:raphael_mobile/ui/members/profile.dart';
import 'package:raphael_mobile/ui/members/routine_editor.dart';

import '../fake_link.dart';
import 'preview.dart';
import 'timetable.dart';
import 'screen_capture.dart';

Future<void> otherScreens(
  WidgetTester tester,
  Preview repo,
  AppLocalizations w,
  Future<void> Function(String, Widget) show,
  Future<void> Function(String) shot,
  Future<void> Function(Finder) tap,
) async {
  final member = repo.member, data = repo.data, room = repo.rooms.single;
  final routine = repo.profiles[member.id]!.rows('routines').first;
  await show('member-options', Profile(member));
  await tap(find.byType(PopupMenuButton<String>));
  await shot('member-options');
  await tap(find.text(w.deleteMember));
  await shot('delete-member');
  await tap(find.text(w.close));
  await tester.enterText(
    find.byKey(const ValueKey('role')),
    data.list('roles')[4] as String,
  );
  await shot('edit-member');
  await show('instructions', Instructions(member));
  await tester.enterText(find.byType(TextFormField), data.str('prompt'));
  await shot('edit-instructions');
  expect(find.text(w.save), findsOneWidget);
  await show('skills', MemberSection(member));
  await show('member-files', MemberSection(member, files: true));
  await show('routine', RoutineEditor(member, routine: routine));
  await tap(find.text(w.daily));
  await shot('routine-frequency');
  await tap(find.text(w.weekdays).last);
  await tap(find.text(w.timeOfDay));
  await shot('routine-time');
  await tap(find.text(w.cancel).last);
  await tap(find.byType(SwitchListTile));
  await shot('paused-routine');
  await show('add-routine', RoutineEditor(member));
  await show('group-page', GroupPage(room));
  await tap(find.text(w.changePeople));
  await shot('edit-group');
  expect(find.byType(GroupEditor), findsOneWidget);
  await tap(find.byTooltip(w.close));
  final source = fixture('rooms.messages')
      .object('result')
      .rows('messages')
      .single;
  final now = fixedNow
      .subtract(const Duration(minutes: 18))
      .millisecondsSinceEpoch;
  Turn post(int id, int? from, String text, {Json details = const {}}) => Turn({
    'id': id,
    'room_id': room.id,
    'thread_id': 8,
    'member_id': from,
    'created': now + id,
    'text': text,
    'status': 'done',
    'attachments': <Json>[],
    'reactions': <String>[],
    ...details,
  });
  final parent = post(
    72,
    member.id,
    data.str('plan'),
    details: {
      'reply_count': 3,
      'reply_thread_id': source['reply_thread_id'],
      'reactions': source['reactions'],
    },
  );
  repo.history[room.thread] = [
    post(71, null, data.str('topic')),
    parent,
    post(73, 8, data.list('extra')[2] as String),
    post(
      74,
      9,
      data.str('files'),
      details: {
        'attachments': [
          {
            'id': 'route.pdf',
            'name': data['filename'],
            'size': 6124,
            'mime': 'application/pdf',
          },
        ],
      },
    ),
  ];
  repo.waiting = fixture('background.waiting.list')
      .rows('examples')
      .first
      .object('result')
      .rows('waiting');
  await show('notice', const Home());
  repo.waiting = [];
  repo.markers[room.thread.key] = {'id': 73};
  await show('group', Conversation(room));
  expect(find.byType(NewLine), findsOneWidget);
  await tester.longPress(find.byType(Message).hitTestable().last);
  await shot('group-menu');
  expect(find.text(w.markUnread), findsOneWidget);
  await tester.tapAt(const Offset(4, 64));
  await tester.pumpAndSettle();
  final input = find.byKey(const Key('input'));
  await tester.enterText(input, '@');
  await shot('mentions');
  await tap(
    find
        .descendant(of: find.byType(Mentions), matching: find.text(member.name))
        .first,
  );
  await shot('mentioned');
  expect(tester.widget<TextField>(input).controller!.text, '@${member.name} ');
  await tester.enterText(input, '');
  final thread = (member: -room.id, conversation: 12);
  repo.parents[thread] = parent;
  repo.history[thread] = [
    for (final (index, from) in <int?>[null, 8, member.id].indexed)
      Turn({
        ...post(75 + index, from, data.list('extra')[index + 1] as String).data,
        'thread_id': thread.conversation,
      }),
  ];
  await show('discussion', Conversation(room, replies: thread));
  expect(find.byTooltip(w.more), findsNothing);
  repo.history[room.thread] = [
    parent,
    post(
      73,
      8,
      data.str('request'),
      details: {
        'owner_questions': [
          {
            ...turn.rows('owner_questions').first,
            'question': data['question'],
            'options': data['options'],
            'descriptions': <String>[],
            'multiple': false,
            'free_text': false,
            'skip': false,
          },
        ],
      },
    ),
  ];
  await show('group-card', Conversation(room));
  final original = find.text(data.str('plan'), findRichText: true).first;
  if (original.hitTestable().evaluate().isEmpty) {
    await tester.drag(find.byType(ListView).first, const Offset(0, 480));
    await tester.pumpAndSettle();
  }
  await tester.longPress(original);
  await shot('group-actions');
  expect(find.text(w.threadReply), findsOneWidget);
  await tester.tapAt(const Offset(150, 80));
  await tester.pumpAndSettle();
  repo.history[member.thread] = [
    repo.conversation({'question': data['ask'], 'text': data['answer']}),
  ];
  await show('dictation', Conversation(member));
  final m = tester.element(input).read<ConversationModel>();
  m.recording = true;
  m.seconds = 10;
  m.refresh();
  await shot('dictation');
  expect(find.text('0:10'), findsOneWidget);
  m.recording = false;
  m.input.text = data.str('voice');
  m.refresh();
  await shot('transcript');
  m.input.clear();
  m.problem = 'models.001';
  m.refresh();
  await shot('dictation-unavailable');
  m.problem = null;
  m.refresh();
  await tester.pump();
  final folder = Directory.systemTemp.createTempSync();
  addTearDown(() => folder.deleteSync(recursive: true));
  Future<void> read({bool Function()? done}) async {
    for (var i = 0; i < 12 && (i == 0 || done?.call() != true); i++) {
      await tester.pump(const Duration(milliseconds: 150));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 65)),
      );
    }
  }

  for (final markdown in [true, false]) {
    final file = data.str(markdown ? 'note' : 'plain');
    final text = markdown
        ? '# ${data['link']}\n\n${data['answer']}\n\n## ${data['work']}\n\n${data.list('extra')[2]}'
        : data.str('body');
    unawaited(
      showPanel<void>(
        tester.element(input),
        FilePreview({
          'name': file,
        }, File('${folder.path}/$file')..writeAsStringSync(text)),
      ),
    );
    final wait = find.byType(Wait);
    await read(done: () => wait.evaluate().isEmpty);
    expect(wait, findsNothing);
    await shot(markdown ? 'markdown' : 'text-file');
    await tap(find.byTooltip(w.close));
  }
  if (output.isNotEmpty) {
    final pdf = await tester.runAsync(() => timetable(folder));
    unawaited(
      showPanel<void>(
        tester.element(input),
        FilePreview({
          'name': data['filename'],
          'mime': 'application/pdf',
        }, pdf!),
      ),
    );
    await read();
    await shot('pdf');
    await tap(find.byTooltip(w.close));
  }
  repo.state = LinkState.offline;
  await show('offline-home', const Home());
  await show('offline-profile', Profile(member));
  await show('offline-instructions', Instructions(member));
  expect(tester.widget<TextField>(find.byType(TextField)).readOnly, isTrue);
  await show('offline-group', Conversation(room));
  await show('offline-routine', RoutineEditor(member, routine: routine));
  repo.history[member.thread] = [];
  await show('empty-thread', Conversation(member));
  final other = repo.members.last;
  repo.profiles[other.id] = {'routines': <Json>[]};
  await show('empty-files', MemberSection(other, files: true));
  await show('empty-profile', Profile(other));
  repo.state = LinkState.connected;
}
