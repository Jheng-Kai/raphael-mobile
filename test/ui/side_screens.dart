import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raphael_mobile/app/lucide.dart';
import 'package:raphael_mobile/data/models/wire.dart';
import 'package:raphael_mobile/data/repositories/phone_repository.dart';
import 'package:raphael_mobile/l10n/app_localizations.dart';
import 'package:raphael_mobile/ui/side/side_list.dart';
import 'package:raphael_mobile/ui/side/side_page.dart';

import '../fake_link.dart';
import 'preview.dart';

Future<void> sideScreens(
  WidgetTester tester,
  Preview repo,
  AppLocalizations w,
  Future<void> Function(String, Widget) show,
  Future<void> Function(String) shot,
  Future<void> Function(Finder) tap,
) async {
  final person = repo.member, t = person.thread, data = repo.data;
  final quote = {'author': person.name, 'text': data['plan']};
  final chat = {
    ...fixture('agent.history.side.list').object('result').rows('chats').single,
    'quote': quote,
    'question': data['voice'],
  };
  final message = {
    ...fixture('agent.history.side.read')
        .object('result')
        .rows('messages')
        .single,
    'quote': quote,
    'question': data['voice'],
    'answer': data.list('extra')[4],
  };
  repo.sides[t.key] = {
    'chats': [chat],
    'replies': {
      chat.str('chat_id'): {
        'messages': [message],
      },
    },
  };
  await show('side-list', SideList(person));
  await tap(find.text(data.str('voice')));
  await shot('side-replies');
  expect(find.byType(SidePage), findsOneWidget);
  await show('ask-side', SidePage(person, t, quote));
  await tester.enterText(
    find.byKey(const Key('side-input')),
    data.str('voice'),
  );
  await shot('side-draft');
  final send = tester.element(find.byIcon(Lucide.arrowUp));
  final colors = Theme.of(send).colorScheme;
  expect(IconTheme.of(send).color, colors.surface);
  expect(colors.surface, isNot(colors.onSurface));
  repo.state = LinkState.offline;
  repo.changed();
  await tap(find.byTooltip(w.send));
  await shot('side-queued');
  expect(find.text(w.queued), findsOneWidget);
  repo.queue.clear();
  repo.sides.clear();
  repo.state = LinkState.connected;
  await show('empty-sides', SideList(person));
}
