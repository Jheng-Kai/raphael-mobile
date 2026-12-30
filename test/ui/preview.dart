import 'dart:async';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:raphael_mobile/data/models/wire.dart';
import 'package:raphael_mobile/data/repositories/phone_repository.dart';

import 'package:raphael_mobile/data/services/link.dart';

import '../fake_link.dart';

final fixedNow = DateTime(2026, 8, 27, 9, 41);
final example = fixture('agent.history.list');
final turn = example.object('result').rows('turns').first;
final permission = example
    .rows('examples')
    .first
    .object('result')
    .rows('turns')
    .first
    .rows('permissions')
    .first;

class PreviewLink extends FakeLink {
  late PhoneRepository phone;
  bool unavailable = false, held = false;
  Completer<LiveFrame?>? next;
  Json? choices;
  Json tasks = {}, task = {};
  @override
  Future<LiveFrame?> nextPicture() => (next = Completer<LiveFrame?>()).future;
  @override
  Future<void> stopPictures() async {
    if (next?.isCompleted == false) {
      next!.complete(null);
    }
  }

  @override
  Future<Json> request(String method, [Json params = const {}]) async {
    calls.add((method, params));
    if (method == 'proactive.overview') return tasks;
    if (method == 'proactive.task' || method == 'proactive.step_assign') {
      return {'task': task};
    }
    if (method == 'members.models') {
      return choices ?? fixture(method).object('result');
    }
    if (method == 'members.set_model') {
      return {
        ...fixture(method).object('result'),
        'current': params['model'],
        'effort': 'low',
      };
    }
    if (method.startsWith('viewer.') && !unavailable) {
      if (method == 'viewer.control') held = params['held'] == true;
      if (method == 'viewer.close') held = false;
      final result = fixture(method).object('result');
      return {...result, if (result.containsKey('held')) 'held': held};
    }
    if (method == 'owner_questions.answer') return {'accepted': true};
    if (method == 'agent.react') return {'ok': true};
    final thread = params.thread;
    final info = phone.profiles[thread.member] ?? {};
    return switch (method) {
      'agent.history.list' => {
        'turns': [for (final t in phone.history[thread] ?? <Turn>[]) t.data],
      },
      'rooms.messages' => {
        'messages': [for (final t in phone.history[thread] ?? <Turn>[]) t.data],
        'parent': phone.parents[thread]?.data,
        'exchange': {if (phone.running.contains(thread)) 'state': 'running'},
      },
      'agent.history.side.list' => {'chats': phone.chats(thread)},
      'agent.history.side.read' => {
        'messages': phone.replies(thread, params.str('chat_id')),
      },
      'conversations.list' => {
        'conversations': phone.conversations[thread.member] ?? [],
      },
      'members.skills.list' || 'members.library' || 'routines.list' => info,
      'messages.search' => {'hits': <Json>[]},
      'members.read' || 'rooms.update' => {},
      'agent_question_open' => phone.current,
      'background.waiting.list' => {'waiting': phone.waiting},
      _ => throw LinkError(method),
    };
  }
}

class Preview extends PhoneRepository {
  Preview(this.data, this.link) : super(link, MemoryCache()) {
    link.phone = this;
    paired = loaded = true;
    state = LinkState.connected;
    version = '0.1.0';
    shared = {
      ...fixture('settings.get').object('result').object('settings'),
      'owner_name': data['owner'],
      'owner_about': data['about'],
      'languages': data['languages'],
    };
    zones = [
      'Asia/Taipei',
      'Asia/Tokyo',
      'America/Los_Angeles',
      'Europe/Berlin',
      'Europe/Paris',
      'Europe/London',
      'Asia/Singapore',
      'Asia/Seoul',
    ];
    computer = data.str('computer');
    timeZone = 'Asia/Taipei';
    final now = clock.now();
    final names = data.list('names');
    members = [
      for (final (index, name) in names.indexed)
        Member({
          'id': index + 7,
          'name': name,
          'main_conversation_id': 42 + index,
          'role': data.list('roles')[index],
          'pinned': index < 3,
          if (index == 0) 'avatar': 'slime:horn-lavender',
          if (index == 1) 'avatar': 'slime:streaks-charcoal',
          'last_at': DateTime(
            now.year,
            now.month,
            now.day -
                (index < 6
                    ? 0
                    : index == 9
                    ? 10
                    : index - 5),
            9,
            40 - index,
          ).millisecondsSinceEpoch,
          'unread': index == 4,
          'activity': index == 5 ? 'working' : 'idle',
          if (index == 5) 'title_key': 'agent.tool.webSearch',
          'preview': data.list('previews')[index],
        }),
    ];
    profiles[member.id] = {
      'instructions': data['instructions'],
      'skills': [
        {'name': data['routine'], 'description': data['prompt']},
      ],
      'routines': [
        {
          ...fixture('routines.list').object('result').rows('routines').first,
          'title': data['routine'],
          'prompt': data['prompt'],
        },
      ],
      'files': [
        {
          ...fixture('members.library').object('result').rows('files').first,
          'name': data['note'],
        },
      ],
    };
    rooms = [
      Room({
        ...fixture('rooms.list').object('result').rows('rooms').single,
        'name': data['group'],
        'member_ids': [7, 8, 9],
        'preview': data['plan'],
        'last_at': now
            .subtract(const Duration(minutes: 4))
            .millisecondsSinceEpoch,
        'unread': false,
      }),
    ];
    conversations[member.id] = fixture('conversations.list')
        .object('result')
        .rows('conversations');
    history[member.thread] = [
      conversation({'text': data['description']}, id: 88),
      for (final i in [2, 6])
        conversation({'text': data.list('extra')[i]}, id: 88 + i),
      conversation({'question': data['topic'], 'text': data['plan']}),
    ];
  }
  final Json data;
  final PreviewLink link;
  Member get member => members.first;
  Turn conversation(Json values, {int id = 91}) => Turn({
    'id': id,
    ...member.thread.params,
    'created_at_ms': DateTime(
      fixedNow.year,
      fixedNow.month,
      fixedNow.day,
      8,
    ).millisecondsSinceEpoch,
    'status': 'done',
    ...values,
  });

  @override
  Future<File> download(Json info) async => File('assets/raphael.png');
}
