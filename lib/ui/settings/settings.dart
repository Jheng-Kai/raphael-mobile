import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/lucide.dart';
import '../../app/theme.dart';
import '../../data/models/wire.dart';
import '../core/face.dart';
import '../core/block.dart';
import 'setting_option.dart';
import 'owner_face.dart';
import 'owner_profile.dart';
import 'zone_picker.dart';
import 'speech_languages.dart';
import '../core/list_page.dart';
import '../core/sheet_bar.dart';
import 'appearance.dart';
import 'languages.dart';
import 'settings_model.dart';

class Settings extends StatefulWidget {
  const Settings({super.key});
  @override
  State<Settings> createState() => _SettingsState();
}

class _SettingsState extends State<Settings> {
  final pages = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (context) => SettingsModel(context.read()),
    child: NavigatorPopHandler<void>(
      onPopWithResult: (_) => pages.currentState?.maybePop(),
      child: Navigator(
        key: pages,
        onGenerateRoute: (_) => MaterialPageRoute<void>(
          builder: (_) => Consumer<SettingsModel>(builder: _settings),
        ),
      ),
    ),
  );

  Widget _settings(BuildContext context, SettingsModel m, Widget? child) {
    final w = context.words;
    final s = m.shared;
    final owner = s.str('owner_name');
    final zone = s.str('routine_timezone');
    return ListPage(
      bar: sheetBar(context, '', close: () => Navigator.of(this.context).pop()),
      padding: const EdgeInsets.fromLTRB(gutter, 14, gutter, 32),
      children: [
        Block([
          SettingOption(
            owner.isEmpty ? w.profile : owner,
            '',
            const OwnerProfile(),
            icon: OwnerFace(owner, s.str('owner_photo'), size: 44),
          ),
        ]),
        const SizedBox(height: 26),
        if (m.failed) Text(w.saveFailed),
        Block([
          SettingOption(
            w.timezone,
            zone.isEmpty ? w.automaticZone : zone,
            const ZonePicker(),
          ),
          for (final (key, label) in [
            ('next_message_prediction', w.prediction),
            ('memory_background', w.memoryBackground),
          ])
            SwitchListTile.adaptive(
              title: Text(label),
              value: s[key] == true,
              onChanged: m.editable ? (v) => m.update(key, v) : null,
            ),
          SettingOption(
            w.transcriptionTitle,
            s
                .list('languages')
                .whereType<String>()
                .map(
                  (id) =>
                      m.languageName(w, id).split(RegExp(r'[（(]')).first.trim(),
                )
                .join(', '),
            const SpeechLanguages(),
          ),
        ]),
        const SizedBox(height: 26),
        Block([
          ListTile(
            leading: const Icon(Lucide.monitor),
            title: Text(
              m.computer.isEmpty ? w.membersPanelTabComputer : m.computer,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              m.connected ? w.connected : w.offline,
              style: context.type.bodySmall,
            ),
          ),
        ]),
        const SizedBox(height: 26),
        Block([
          SwitchListTile.adaptive(
            title: Text(w.haptics),
            value: m.haptics,
            onChanged: (value) => m.choose('haptics', value),
          ),
          SettingOption(
            w.appearance,
            Appearance.labels(context)[m.selected('theme')] ?? w.system,
            const Appearance(),
          ),
          SettingOption(
            w.language,
            Languages.names[m.selected('language')] ?? w.system,
            const Languages(),
          ),
        ]),
        const SizedBox(height: 26),
        Block([
          SettingOption(
            w.licenses,
            '',
            Theme(
              data: Theme.of(context).copyWith(
                appBarTheme: Theme.of(context).appBarTheme.copyWith(
                  centerTitle: false,
                  leadingWidth: 80,
                  toolbarHeight: sheetBarHeight,
                  titleSpacing: 0,
                  titleTextStyle: context.type.titleMedium,
                ),
                iconButtonTheme: IconButtonThemeData(
                  style: IconButton.styleFrom(
                    fixedSize: const Size.square(44),
                    backgroundColor: context.colors.surfaceContainerLowest,
                    elevation: 3,
                    shadowColor: menuShadow,
                  ),
                ),
              ),
              child: LicensePage(
                applicationName: w.raphael,
                applicationVersion: m.version,
              ),
            ),
          ),
        ]),
        const SizedBox(height: 26),
        Block([
          ListTile(
            title: Text(w.unpair),
            onTap: () async {
              final yes = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog.adaptive(
                  title: Text(w.confirmUnpair, style: context.type.titleMedium),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: Text(w.cancel),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: Text(w.unpair),
                    ),
                  ],
                ),
              );
              if (yes == true) await m.unpair();
            },
          ),
        ]),
        const SizedBox(height: 48),
        Center(child: Face(Member({'id': 0}), size: 50)),
        const SizedBox(height: 14),
        Text(
          w.raphael,
          textAlign: TextAlign.center,
          style: context.type.titleMedium,
        ),
        Text(
          m.version,
          semanticsLabel: [w.version, m.version].join(' '),
          textAlign: TextAlign.center,
          style: context.type.bodySmall,
        ),
      ],
    );
  }
}
