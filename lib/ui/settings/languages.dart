import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/lucide.dart';
import '../../app/theme.dart';
import '../core/list_page.dart';
import '../core/sheet_bar.dart';
import 'settings_model.dart';

class Languages extends StatelessWidget {
  const Languages({super.key});
  static const names = {
    'en': 'English',
    'zh-TW': '繁體中文',
    'zh-CN': '简体中文',
    'ja': '日本語',
    'ko': '한국어',
    'fr': 'Français',
    'es': 'Español',
    'de': 'Deutsch',
    'it': 'Italiano',
    'pt-BR': 'Português',
    'ru': 'Русский',
    'tr': 'Türkçe',
    'id': 'Bahasa Indonesia',
    'th': 'ไทย',
    'vi': 'Tiếng Việt',
  };
  @override
  Widget build(BuildContext context) {
    final m = context.watch<SettingsModel>();
    return ListPage(
      bar: sheetBar(context, context.words.language, back: true),
      padding: const EdgeInsets.all(gutter),
      children: [
        Material(
          color: context.colors.surfaceContainer,
          borderRadius: blockRadius,
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (final option in {
                'system': context.words.system,
                ...names,
              }.entries)
                ListTile(
                  title: Text(option.value),
                  selected: m.selected('language') == option.key,
                  trailing: m.selected('language') == option.key
                      ? const Icon(Lucide.check)
                      : null,
                  onTap: () => m.choose('language', option.key),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
