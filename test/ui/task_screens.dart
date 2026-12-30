import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raphael_mobile/data/models/wire.dart';
import 'package:raphael_mobile/data/repositories/phone_repository.dart';
import 'package:raphael_mobile/l10n/app_localizations.dart';
import 'package:raphael_mobile/ui/tasks/task_page.dart';
import 'package:raphael_mobile/ui/tasks/tasks_page.dart';

import '../fake_link.dart';
import 'preview.dart';

Future<void> taskScreens(
  WidgetTester tester,
  Preview repo,
  AppLocalizations w,
  Future<void> Function(String, Widget) show,
  Future<void> Function(String) shot,
  Future<void> Function(Finder) tap,
) async {
  final data = repo.data;
  final overview = fixture('proactive.overview').object('result');
  final sample = fixture('proactive.task');
  final texts = data.list('ideas');
  final proposals = overview.rows('proposals');
  final active = overview.rows('active').first;
  final step = {
    ...sample.object('result').object('task').rows('steps').first,
    'goal': texts[2],
    'note': texts[3],
    'member_name': repo.member.name,
  };
  final first = {
    ...active,
    'title': texts.first,
    'goal': texts[1],
    'steps': [step],
  };
  repo.link.tasks = {
    ...overview,
    'proposals': [
      {
        ...proposals.first,
        'title': texts[4],
        'reason': texts[5],
        'steps': <Json>[],
      },
      {
        ...proposals.last,
        'title': data['routine'],
        'reason': texts[6],
        'routine': {
          ...proposals.last.object('routine'),
          'member_name': repo.member.name,
          'prompt': data['prompt'],
        },
      },
    ],
    'active': [
      first,
      {
        ...first,
        'id': 24,
        'state': 'needs',
        'title': texts[7],
        'goal': texts[8],
      },
      {
        ...first,
        'id': 25,
        'state': 'review',
        'title': texts[9],
        'goal': texts[10],
      },
    ],
    'ended': [
      {
        ...overview.rows('ended').first,
        'title': data['link'],
        'goal': texts[11],
      },
    ],
  };
  repo.link.task = first;
  await show('ideas', const TasksPage());
  await tester.drag(
    find.byType(SingleChildScrollView).first,
    const Offset(0, -700),
  );
  await tester.pumpAndSettle();
  await shot('tasks');
  await show('running', const TaskPage(23));
  final thread = (member: 0, conversation: first.number('conversation_id'));
  final events = fixture('agent.history.list')
      .rows('examples')
      .firstWhere((e) => e.object('params')['member_id'] == 0)
      .object('result')
      .rows('turns')
      .first
      .rows('messages');
  repo.history[thread] = [
    Turn({
      ...repo.conversation({'question': texts[1], 'text': texts[11]}).data,
      ...thread.params,
      'messages': [
        {
          ...events.first,
          'task_card': {
            ...events.first.object('task_card'),
            'title': texts.first,
            'text': texts[11],
          },
        },
        {
          ...events.last,
          'proposal_card': {
            ...events.last.object('proposal_card'),
            'title': texts[4],
            'reason': texts[5],
          },
        },
      ],
    }),
  ];
  await tap(find.text(w.tasksOpenChat));
  await shot('task-chat');
  await tap(find.byTooltip(w.back));
  final card = fixture('background.waiting.list')
      .object('result')
      .rows('waiting')
      .singleWhere((q) => q['task_id'] == 25 && q['permission'] != null);
  repo.waiting = [
    {
      ...card,
      'permission': {
        ...card.object('permission'),
        'facts': {
          ...permission.object('facts'),
          'description': data['explain'],
        },
      },
    },
  ];
  for (final (i, name) in [
    'task-answer',
    'result',
    'task-member',
    'assign',
  ].indexed) {
    final t = sample.rows('examples')[i].object('result').object('task');
    final wait = t.object('waiting');
    repo.link.task = {
      ...first,
      'state': t['state'],
      'steps': [
        {
          ...step,
          'state': t.rows('steps').first['state'],
          if (i == 1) 'result': texts[11],
        },
      ],
      if (wait.isNotEmpty)
        'waiting': {
          ...wait,
          if (i == 2)
            'fields': {
              ...wait.object('fields'),
              'name': data.list('names')[1],
              'role': data.list('roles').first,
              'instructions': data['instructions'],
            },
          if (i == 3)
            'candidates': [
              for (final (n, c) in wait.rows('candidates').indexed)
                {...c, 'name': data.list('names')[n]},
            ],
        },
    };
    if (i == 0) {
      expect(repo.questionFor(wait)?['task_id'], 25);
    }
    await show(name, const TaskPage(23));
    if (i == 0) expect(find.text(w.allow), findsOneWidget);
  }
  await tap(find.text(w.tasksAssign(data.list('names')[1] as String)));
  expect(
    repo.link.calls.any(
      (c) => c.$1 == 'proactive.step_assign' && c.$2['member_id'] == 8,
    ),
    isTrue,
  );
  repo.state = LinkState.offline;
  await show('offline-tasks', const TasksPage());
  await show('offline-task', const TaskPage(23));
  repo.state = LinkState.connected;
  repo.link.tasks = {
    'proposals': <Json>[],
    'active': <Json>[],
    'ended': <Json>[],
  };
  await tester.runAsync(repo.refreshTasks);
  await show('empty-tasks', const TasksPage());
  expect(find.text(w.tasksTasksEmpty), findsOneWidget);
  repo.waiting = [];
}
