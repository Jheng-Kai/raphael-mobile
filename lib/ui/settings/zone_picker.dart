import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/lucide.dart';
import '../../app/theme.dart';
import '../core/connection_line.dart';
import '../core/search_field.dart';
import '../core/sheet_bar.dart';
import 'settings_model.dart';

class ZonePicker extends StatefulWidget {
  const ZonePicker({super.key});
  @override
  State<ZonePicker> createState() => _ZonePickerState();
}

class _ZonePickerState extends State<ZonePicker> {
  String query = '';
  @override
  Widget build(BuildContext context) {
    final m = context.watch<SettingsModel>(), w = context.words;
    final current = m.shared['routine_timezone'];
    final options = {
      'UTC',
      m.repo.timeZone,
      if (current is String && current.isNotEmpty) current,
      ...m.repo.zones,
    }.toList()..sort();
    String name(String id) => id.isEmpty
        ? w.automaticZone
        : id == 'Asia/Taipei' && w.localeName == 'zh_TW'
        ? w.taipei
        : id;
    final zones = ['', ...options]
        .where(
          (zone) => [
            name(zone),
            zone,
          ].any((s) => s.toLowerCase().replaceAll('_', ' ').contains(query)),
        )
        .toList();
    return Scaffold(
      appBar: sheetBar(context, w.timezone, back: true),
      body: Column(
        children: [
          const ConnectionLine(),
          Padding(
            padding: const EdgeInsets.all(gutter),
            child: TextField(
              decoration: searchField(context, w.timezoneSearch),
              onChanged: (v) => setState(() => query = v.trim().toLowerCase()),
            ),
          ),
          if (m.failed) Text(w.saveFailed),
          if (zones.isEmpty) Text(w.noMatch, style: context.type.bodySmall),
          Expanded(
            child: ListView.builder(
              itemCount: zones.length,
              itemBuilder: (context, i) {
                final zone = zones[i];
                return ListTile(
                  title: Text(name(zone)),
                  enabled: m.editable,
                  selected: current == zone,
                  trailing: current == zone ? const Icon(Lucide.check) : null,
                  onTap: () async {
                    if (await m.update('routine_timezone', zone) &&
                        context.mounted) {
                      Navigator.pop(context);
                    }
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
