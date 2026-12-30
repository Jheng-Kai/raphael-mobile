import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter/cupertino.dart'
    show CupertinoThemeData, CupertinoTextThemeData;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import 'package:raphael_mobile/app/lucide.dart';
import 'package:raphael_mobile/app/theme.dart';
import 'package:raphael_mobile/data/models/wire.dart';
import 'package:raphael_mobile/data/repositories/phone_repository.dart';
import 'package:raphael_mobile/l10n/app_localizations.dart';
import 'package:raphael_mobile/ui/conversation/conversation.dart';
import 'package:raphael_mobile/ui/conversation/message.dart';
import 'package:raphael_mobile/ui/members/home.dart';
import 'package:raphael_mobile/ui/members/member_row.dart';
import 'package:raphael_mobile/ui/members/profile.dart';
import 'package:raphael_mobile/ui/pairing/scanner.dart';
import 'package:raphael_mobile/ui/pairing/welcome.dart';
import 'package:raphael_mobile/ui/settings/languages.dart';

import '../fake_link.dart';

import 'package:raphael_mobile/ui/conversation/emoji_grid.dart';

import 'package:raphael_mobile/ui/models/provider_mark.dart';

import 'camera.dart';
import 'computer_screens.dart';
import 'preview.dart';
import 'other_screens.dart';
import 'task_screens.dart';
import 'side_screens.dart';
import 'screen_capture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    MobileScannerPlatform.instance = PreviewCamera();
    await loadArtwork();
    await emojiData;
    await providerMarks;
    await loadPreviewAssets();
  });
  test('member bubble colors keep the desktop contrast choices', () {
    final faces = artwork.object('faces').values.whereType<Json>();
    for (final (hex, fill, words) in [
      ('#3DB5FF', '#3092ce', 'light'),
      ('#FFC83C', '#ffc83c', 'dark'),
      ('#905AFB', '#905afb', 'light'),
    ]) {
      final bubble = faces
          .firstWhere((f) => f['color'] == hex)
          .object('bubble');
      expect(bubble['fill'], fill);
      expect(bubble['words'], words);
    }
    expect(artwork.object('raphael').object('accent').list('light'), [
      51,
      156,
      219,
    ]);
    expect(Member({'id': 0}).accent(Brightness.dark).toARGB32(), 0xff3db5ff);
  });
  test('the phone offers exactly the desktop languages', () {
    expect(Languages.names, hasLength(15));
    final supported = AppLocalizations.supportedLocales
        .map((l) => l.toLanguageTag())
        .toSet();
    expect(supported, {...Languages.names.keys, 'pt', 'zh'});
  });

  for (final locale in [const Locale('en'), const Locale('zh', 'TW')]) {
    for (final mode in ['light', 'dark', 'large']) {
      testWidgets('phone screens and cards $mode ${locale.toLanguageTag()}', (
        tester,
      ) async {
        final shadows = debugDisableShadows;
        debugDisableShadows = false;
        tester.view.physicalSize = const Size(1180 / 3, 852);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        try {
          await withClock(
            Clock.fixed(fixedNow),
            () => screens(tester, locale, mode),
          );
        } finally {
          debugDisableShadows = shadows;
        }
      });
    }
  }
}

Future<void> screens(WidgetTester tester, Locale locale, String mode) async {
  final language = locale.toLanguageTag();
  final data = decodeObject(
    File('test/ui/fixtures/$language.json').readAsStringSync(),
  );
  final repo = Preview(data, PreviewLink());
  if (mode == 'dark') repo.options['theme'] = 'dark';
  addTearDown(repo.dispose);
  final member = repo.member;
  final key = GlobalKey();
  final pictures = mode != 'large';
  final w = await AppLocalizations.delegate.load(locale);
  final base = phoneTheme(mode == 'dark' ? Brightness.dark : Brightness.light);
  final text = base.textTheme.apply(
    fontFamilyFallback: const ['CJK', 'Simplified', 'Hangul', 'Emoji', 'Thai'],
  );
  final theme = base.copyWith(
    platform: TargetPlatform.iOS,
    cupertinoOverrideTheme: CupertinoThemeData(
      brightness: base.brightness,
      textTheme: CupertinoTextThemeData(
        dateTimePickerTextStyle: base.textTheme.titleLarge!.copyWith(
          fontFamily: 'Roboto',
          fontFamilyFallback: const ['CJK', 'Simplified', 'Hangul'],
          fontWeight: FontWeight.normal,
        ),
      ),
    ),
    textTheme: text,
    listTileTheme: base.listTileTheme.copyWith(
      subtitleTextStyle: text.bodySmall,
    ),
  );
  Future<void> shot(String name) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();
    expect(tester.takeException(), isNull, reason: name);
    if (pictures) await capture(tester, key, language, '$name-$mode');
  }

  Future<void> show(String name, Widget page) async {
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: ChangeNotifierProvider<PhoneRepository>.value(
          value: repo,
          child: MaterialApp(
            key: ValueKey(name),
            debugShowCheckedModeBanner: false,
            theme: theme,
            locale: locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(pictures ? 1 : 2),
                padding: const EdgeInsets.only(top: 59, bottom: 30),
                disableAnimations: true,
              ),
              child: child!,
            ),
            home: page,
          ),
        ),
      ),
    );
    await shot(name);
    expect(find.byType(page.runtimeType), findsOneWidget);
    expect(
      Localizations.localeOf(tester.element(find.byType(page.runtimeType))),
      locale,
    );
  }

  Future<void> tap(Finder finder) async {
    await Scrollable.ensureVisible(tester.element(finder.first), alignment: .5);
    await tester.pumpAndSettle();
    await tester.tap(finder.first);
    await tester.pumpAndSettle();
  }

  await show('welcome', const Welcome());
  expect(find.text(w.raphael), findsOneWidget);
  expect(
    tester.getTopLeft(find.byKey(const Key('paste'))).dy,
    greaterThan(650),
  );
  await show('scanner', const Scanner());
  repo.pairing = true;
  await show('approval', const Welcome());
  repo.pairing = false;
  repo.problem = 'expired';
  await show('expired', const Welcome());
  repo.problem = null;

  await show('home', const Home());
  expect(find.text(w.yesterday), findsOneWidget);
  final day = find.text(data.str('weekday'));
  if (day.evaluate().isEmpty) {
    await tester.drag(
      find.byType(CustomScrollView).first,
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();
    expect(day, findsOneWidget);
    await tester.drag(
      find.byType(CustomScrollView).first,
      const Offset(0, 350),
    );
    await tester.pumpAndSettle();
  } else {
    expect(day, findsOneWidget);
  }
  expect(find.text(data.list('roles')[3] as String), findsOneWidget);
  final rows = find.byType(MemberRow);
  expect(tester.getSize(rows.at(0)).height, tester.getSize(rows.at(2)).height);
  await tap(find.byTooltip(w.search));
  tester.view.viewInsets = const FakeViewPadding(bottom: 290);
  await shot('search');
  await tester.enterText(
    find.byKey(const Key('search-field')),
    data.str('query'),
  );
  await tester.testTextInput.receiveAction(TextInputAction.search);
  tester.view.resetViewInsets();
  await shot('results');
  await tap(find.byTooltip(w.filter));
  await shot('filter');
  await tester.tapAt(tester.getCenter(find.text(w.all).last));
  await tester.pumpAndSettle();
  expect(find.text(w.all), findsNothing);
  await tap(find.byTooltip(w.filter));
  await tester.tapAt(tester.getCenter(find.text(w.membersRoutines).last));
  await tester.pumpAndSettle();
  await shot('filtered');
  expect(find.text(w.membersRoutines), findsOneWidget);
  expect(find.text(w.messages), findsNothing);
  await tap(find.byTooltip(w.filter));
  await tester.tapAt(tester.getCenter(find.text(w.all).last));
  await tester.pumpAndSettle();
  expect(find.text(w.messages), findsWidgets);
  await tap(find.byIcon(Lucide.clear));
  expect(find.text(w.messages), findsNothing);
  await tester.enterText(
    find.byKey(const Key('search-field')),
    data.str('emptyQuery'),
  );
  await shot('no-results');
  await tap(find.byTooltip(w.close));
  await tap(find.byTooltip(w.add));
  await shot('compose');
  await tap(find.text(w.newGroup));
  await shot('new-group');
  await tap(find.text(member.name).last);
  await tap(find.text(repo.members[1].name).last);
  await shot('group-chips');
  await tap(find.byTooltip(w.close));
  await tap(find.byTooltip(w.add));
  await tap(find.text(w.newMember));
  await shot('new-member');
  expect(find.text(w.suggestCoordinator), findsOneWidget);
  await tap(find.text(w.customMember));
  await shot('custom-member');
  await tester.enterText(
    find.byKey(const ValueKey('name')),
    data.str('newName'),
  );
  await shot('named-member');
  await tap(find.byTooltip(w.close));

  await tester.runAsync(() async {
    await precacheImage(
      const AssetImage('assets/raphael.png'),
      tester.element(find.byType(Home)),
    );
  });
  await tap(find.byTooltip(w.settings));
  await shot('settings');
  await tap(find.text(data.str('owner')));
  await shot('owner');
  expect(find.byKey(const Key('owner-name')), findsOneWidget);
  await tap(find.byTooltip(w.back));
  await tap(find.text(w.timezone));
  await shot('zones');
  await tap(find.byTooltip(w.back));
  await tap(find.text(w.transcriptionTitle));
  await shot('speech');
  await tap(find.byTooltip(w.back));
  repo.state = LinkState.offline;
  repo.changed();
  await shot('settings-offline');
  await tap(find.text(data.str('owner')));
  await shot('owner-offline');
  expect(
    tester.widget<TextField>(find.byKey(const Key('owner-name'))).readOnly,
    isTrue,
  );
  await tap(find.byTooltip(w.back));
  repo.state = LinkState.connected;
  repo.changed();
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text(w.unpair));
  await tester.pumpAndSettle();
  await shot('settings-bottom');
  await tap(find.text(w.unpair));
  await shot('unpair');
  expect(find.text(w.confirmUnpair), findsOneWidget);
  await tap(find.text(w.cancel));
  expect(repo.paired, isTrue);
  await tap(find.text(w.appearance));
  await shot('appearance');
  await tap(find.text(w.light));
  expect(repo.options['theme'], 'light');
  await tap(find.text(mode == 'dark' ? w.dark : w.system));
  expect(repo.options['theme'], mode == 'dark' ? 'dark' : 'system');
  expect(find.text(w.dark), findsOneWidget);
  await tap(find.byTooltip(w.back));
  await tap(find.text(w.language));
  await shot('languages');
  await tap(find.byTooltip(w.back));
  {
    await tap(find.text(w.licenses));
    await shot('licenses');
    expect(find.byType(LicensePage), findsOneWidget);
    expect(find.byType(ListTile), findsWidgets);
    Navigator.pop(tester.element(find.byType(LicensePage)));
    await tester.pumpAndSettle();
  }
  await tap(find.byTooltip(w.close));
  await tap(find.text(member.name));
  expect(find.byType(Conversation), findsOneWidget);
  await tap(find.text(member.name));
  await shot('profile');
  expect(find.byType(Profile), findsOneWidget);
  await tap(find.byTooltip(w.back));
  expect(find.byType(Conversation), findsOneWidget);

  Future<void> chat(String name, Json values) async {
    repo.history[member.thread] = [repo.conversation(values)];
    await show(name, Conversation(member));
  }

  await tap(find.byKey(const Key('models')));
  final brand = find.descendant(
    of: find.byType(ProviderMark),
    matching: find.byType(Image),
  );
  final logo = tester.widget<Image>(brand).image;
  final brandContext = tester.element(brand);
  await tester.runAsync(() => precacheImage(logo, brandContext));
  await shot('models');
  await tap(find.text(w.chooseLow));
  await shot('effort');
  await tap(find.byKey(const Key('choose-model')));
  expect(repo.choices(member.id)['effort'], 'low');
  repo.state = LinkState.offline;
  repo.changed();
  await tap(find.byKey(const Key('models')));
  await shot('offline-models');
  await tap(find.byTooltip(w.close));
  repo.state = LinkState.connected;
  repo.link.choices = {'member_id': member.id, 'sources': <Json>[]};
  await tap(find.byKey(const Key('models')));
  await shot('empty-models');
  await tap(find.byTooltip(w.close));
  repo.link.choices = {
    ...fixture('members.models').rows('examples').first.object('result'),
    'member_id': member.id,
  };
  await tap(find.byKey(const Key('models')));
  await shot('unavailable-models');
  await tap(find.byTooltip(w.close));
  repo.link.choices = null;
  await chat('thread', {'question': data['ask'], 'text': data['answer']});
  {
    if (!pictures) {
      final list = tester.widget<ListView>(find.byType(ListView).first);
      list.controller!.jumpTo(list.controller!.position.maxScrollExtent);
      await tester.pumpAndSettle();
    }
    final original = find.text(data.str('ask'));
    final anchor = tester.getTopLeft(original);
    await tester.longPress(original);
    await shot('message-menu');
    expect((tester.getTopLeft(original) - anchor).distance, lessThan(2));
    expect(find.text(w.copy), findsOneWidget);
    await tap(find.byTooltip(w.emojiMore));
    await shot('reactions');
    expect(find.text('😀'), findsOneWidget);
    await tap(
      find.descendant(
        of: find.byType(EmojiGrid),
        matching: find.byTooltip(w.back),
      ),
    );
    await tap(find.text('👍'));
    expect(
      repo.link.calls
          .firstWhere((c) => c.$1 == 'agent.react')
          .$2['message_key'],
      'owner',
    );
    await tester.longPress(original);
    await tester.pumpAndSettle();
    await tap(find.text(w.reply));
    await tester.enterText(find.byKey(const Key('input')), data.str('reply'));
    await shot('reply');
    expect(find.byKey(const Key('send')), findsOneWidget);
    await tap(find.byIcon(Lucide.add));
    await shot('attachments');
    expect(
      tester.getBottomLeft(find.text(w.attach)).dy,
      lessThan(tester.getTopLeft(find.byIcon(Lucide.add)).dy),
    );
    await tester.tapAt(const Offset(300, 300));
    await tester.pumpAndSettle();
    repo.drafts.clear();
  }
  final options = data.list('options').cast<String>();
  final question = {
    ...turn.rows('owner_questions').first,
    'question': data['question'],
    'options': options,
    'descriptions': <String>[],
    'multiple': false,
    'skip': false,
    'free_text': false,
  };
  await chat('question', {
    'question': data['request'],
    'owner_questions': [question],
  });
  expect(find.byKey(const Key('answer')), findsNothing);
  await tap(find.text(options.first));
  await shot('answered');
  expect(find.byIcon(Lucide.check), findsOneWidget);
  expect(find.text(options.last), findsNothing);
  expect(
    repo.link.calls
        .where((c) => c.$1 == 'owner_questions.answer')
        .single
        .$2['answer'],
    options.first,
  );
  await chat('dismissed', {
    'owner_questions': [
      {
        ...question,
        'state': 'skipped',
        'result': {'skipped': true},
      },
    ],
  });
  await chat('multiple', {
    'owner_questions': [
      {
        ...question,
        'question': data['multi'],
        'multiple': true,
        'skip': true,
        'free_text': true,
      },
    ],
  });
  expect(find.byKey(const Key('answer')), findsOneWidget);
  final facts = {...permission.object('facts'), 'description': data['explain']};
  await chat('permission', {
    'text': data['confirm'],
    'permissions': [
      {...permission, 'facts': facts},
    ],
  });
  expect(find.text(facts.str('command'), findRichText: true), findsOneWidget);
  final settled = example
      .rows('examples')
      .lastWhere((e) => e.object('params').number('member_id') == 7)
      .object('result')
      .rows('turns')
      .first
      .rows('permissions');
  final detailed = settled.last.object('facts');
  await chat('permission-details', {
    'permissions': [
      {
        ...permission,
        'facts': {
          ...detailed,
          'verb': w.approvalUpdateMember('').trim(),
          'fields': [
            {
              'label': 'targets',
              'value': data.list('names').take(2).join(', '),
            },
          ],
          'more': [
            for (final i in [0, 1])
              {
                'name': w.role,
                'group': data.list('names')[i],
                'value': data.list('roles')[i],
              },
          ],
        },
      },
    ],
  });
  await tap(find.text(w.cardsShow));
  await shot('permission-more');
  expect(find.text(w.showLess), findsOneWidget);
  expect(
    find.text(data.list('roles')[1] as String, findRichText: true),
    findsOneWidget,
  );
  final save = fixture('agent_question_open')
      .rows('examples')
      .first
      .object('result')
      .object('permission');
  await chat('permission-warning', {
    'permissions': [
      {
        ...save,
        'facts': {
          ...save.object('facts'),
          'target': data['note'],
          'warnings': ['replace'],
          'fields': [
            {'label': 'content', 'value': data['plan']},
          ],
        },
      },
    ],
  });
  expect(find.text(w.approvalReplace), findsOneWidget);
  {
    for (final (state, label) in [
      ('allowed', w.allowed),
      ('denied', w.cardsDenied),
      ('expired', w.expired),
    ]) {
      await chat('decision-$state', {
        'permissions': [
          {...settled.first, 'state': state, 'facts': facts},
        ],
      });
      final line = find.textContaining('$label · ');
      expect(line, findsOneWidget);
      await tap(line);
      expect(
        find.text(facts.str('command'), findRichText: true),
        findsOneWidget,
      );
    }
    await chat('decision-cancelled', {
      'text': data['confirm'],
      'permissions': [
        {...settled.first, 'state': 'cancelled'},
      ],
    });
    expect(find.text(w.cancelled), findsNothing);
  }
  await chat('draft', {
    'text': data['mail'],
    'drafts': [
      {
        ...turn.rows('drafts').first,
        'subject': data['subject'],
        'from': {'name': data['from']},
        'body': data['body'],
      },
    ],
  });
  expect(find.text(w.mailTitle), findsOneWidget);
  expect(find.text(w.discard), findsOneWidget);
  await chat('files', {
    'text': data['files'],
    'cards': [
      {
        'id': 'notes.pdf',
        'name': data['filename'],
        'mime': 'application/pdf',
        'size': 8192,
      },
      {
        'kind': 'link',
        'title': data['link'],
        'url': 'https://example.com/route',
        'description': data['description'],
      },
      {'kind': 'other', 'title': data['unknown']},
    ],
  });
  await tester.runAsync(() async {
    await precacheImage(
      FileImage(File('assets/raphael.png')),
      tester.element(find.byType(Conversation)),
    );
  });
  await chat('picture', {
    'text': data['picture'],
    'cards': [
      {'id': 'art.png', 'name': 'Portrait.png', 'mime': 'image/png', 'size': 1},
    ],
  });
  final image = tester.widget<RawImage>(find.byType(RawImage));
  expect(image.image, isNotNull);
  expect(tester.getSize(find.byType(RawImage)).height, greaterThan(100));
  await tap(find.byType(Image));
  await shot('picture-view');
  await tap(find.text(w.close));
  await chat('working', {
    'status': 'running',
    'question': data['work'],
    'messages': [
      {'kind': 'progress', 'text': data['progress']},
    ],
  });
  repo.state = LinkState.offline;
  await chat('offline', {'text': data['plan']});
  repo.state = LinkState.connected;
  final extra = data.list('extra');
  repo.history[member.thread] = [
    repo.conversation({'question': data['ask'], 'text': data['answer']}),
    for (var i = 1; i < extra.length; i += 2)
      repo.conversation({
        'question': extra[i],
        'text': extra[i + 1],
      }, id: 91 + i),
    repo.conversation({'text': extra.first}, id: 105),
  ];
  await show('history', Conversation(member));
  await tester.drag(find.byType(ListView).first, const Offset(0, 220));
  await tester.pumpAndSettle();
  await shot('scrolled');
  expect(find.byTooltip(w.latest), findsOneWidget);
  repo.history[member.thread] = [
    ...repo.history[member.thread]!,
    repo.conversation({'text': data['plan']}, id: 106),
  ];
  repo.changed();
  await shot('new-messages');
  expect(find.byTooltip(w.newMessages('1')), findsOneWidget);
  await tap(find.byTooltip(w.newMessages('1')));
  expect(find.byTooltip(w.latest), findsNothing);
  expect(find.byType(Message), findsWidgets);
  await otherScreens(tester, repo, w, show, shot, tap);
  await sideScreens(tester, repo, w, show, shot, tap);
  await taskScreens(tester, repo, w, show, shot, tap);
  await computerScreens(tester, repo, w, show, shot, tap);
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
}
