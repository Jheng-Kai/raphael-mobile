import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/lucide.dart';
import '../../app/theme.dart';
import '../../data/models/wire.dart';
import '../../data/repositories/phone_repository.dart';
import '../core/block.dart';
import 'routine_model.dart';

String scheduleTime(BuildContext context, Json schedule) {
  final zone = schedule.str('timezone');
  final local = context.read<PhoneRepository>().timeZone;
  return [
    schedule.str('time'),
    if (zone.isNotEmpty && zone != local) zone,
  ].join(' · ');
}

String scheduleLabel(BuildContext context, Json schedule) {
  final w = context.words;
  return [
    if (schedule['kind'] == 'daily')
      w.daily
    else if (schedule['kind'] == 'weekdays')
      w.weekdays,
    scheduleTime(context, schedule),
  ].where((s) => s.isNotEmpty).join(' · ');
}

class RoutineSchedule extends StatelessWidget {
  const RoutineSchedule({super.key});

  Future<TimeOfDay?> _time(BuildContext context, TimeOfDay initial) async {
    if (Theme.of(context).platform != TargetPlatform.iOS) {
      return showTimePicker(context: context, initialTime: initial);
    }
    var choice = initial;
    return showCupertinoModalPopup<TimeOfDay>(
      context: context,
      builder: (context) => Material(
        color: context.colors.surfaceContainerLowest,
        borderRadius: BorderRadius.vertical(top: sheetCorners.topLeft),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: gutter,
                  vertical: gap,
                ),
                child: Row(
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(context.words.cancel),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () => Navigator.pop(context, choice),
                      child: Text(context.words.save),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 216,
                child: CupertinoDatePicker(
                  mode: CupertinoDatePickerMode.time,
                  use24hFormat: MediaQuery.alwaysUse24HourFormatOf(context),
                  initialDateTime: DateTime(
                    2000,
                    1,
                    1,
                    choice.hour,
                    choice.minute,
                  ),
                  onDateTimeChanged: (d) => choice = TimeOfDay.fromDateTime(d),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final m = context.watch<RoutineModel>(), w = context.words;
    final online = m.repo.online && !m.busy;
    final kinds = {'daily': w.daily, 'weekdays': w.weekdays};
    final kind = m.schedule.str('kind');
    final time = scheduleTime(context, m.schedule);
    void change(String? value) {
      if (value == null || !context.mounted) return;
      m.schedule = {...m.schedule, 'kind': value};
      m.refresh();
    }

    return Block([
      if (kinds.containsKey(kind)) ...[
        if (Theme.of(context).platform == TargetPlatform.iOS)
          ListTile(
            enabled: online,
            title: Text(kinds[kind]!),
            trailing: const Icon(Lucide.sort),
            onTap: () async {
              final value = await showCupertinoModalPopup<String>(
                context: context,
                builder: (context) => CupertinoActionSheet(
                  actions: [
                    for (final e in kinds.entries)
                      CupertinoActionSheetAction(
                        onPressed: () => Navigator.pop(context, e.key),
                        child: Text(e.value, style: context.type.bodyLarge),
                      ),
                  ],
                  cancelButton: CupertinoActionSheetAction(
                    onPressed: () => Navigator.pop(context),
                    child: Text(w.cancel, style: context.type.titleMedium),
                  ),
                ),
              );
              change(value);
            },
          )
        else
          ListTile(
            title: DropdownButton<String>(
              value: kind,
              isExpanded: true,
              items: [
                for (final e in kinds.entries)
                  DropdownMenuItem(value: e.key, child: Text(e.value)),
              ],
              onChanged: online ? change : null,
            ),
          ),
        ListTile(
          enabled: online,
          title: Row(
            children: [
              Expanded(child: Text(w.timeOfDay)),
              const SizedBox(width: gap),
              Expanded(
                flex: 2,
                child: Text(
                  time,
                  textAlign: TextAlign.end,
                  style: context.type.bodySmall,
                ),
              ),
            ],
          ),
          onTap: () async {
            final parts = m.schedule.str('time').split(':');
            final selected = await _time(
              context,
              TimeOfDay(
                hour: int.parse(parts.first),
                minute: int.parse(parts.last),
              ),
            );
            if (selected != null && context.mounted) {
              m.schedule = {
                ...m.schedule,
                'time':
                    '${selected.hour.toString().padLeft(2, '0')}:${selected.minute.toString().padLeft(2, '0')}',
              };
              m.refresh();
            }
          },
        ),
      ] else
        ListTile(title: Text(w.openOnComputer)),
      SwitchListTile.adaptive(
        value: m.enabled,
        title: Text(w.enabled),
        onChanged: online
            ? (value) {
                m.enabled = value;
                m.refresh();
              }
            : null,
      ),
    ]);
  }
}
