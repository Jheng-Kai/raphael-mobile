import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app/theme.dart';

String messageTime(BuildContext context, int stamp, {bool thread = false}) {
  final time = DateTime.fromMillisecondsSinceEpoch(stamp);
  final now = clock.now();
  final locale = Localizations.localeOf(context).toString();
  final hour = MaterialLocalizations.of(context)
      .formatTimeOfDay(TimeOfDay.fromDateTime(time));
  final days = DateTime.utc(
    now.year,
    now.month,
    now.day,
  ).difference(DateTime.utc(time.year, time.month, time.day)).inDays;
  if (days == 0 && !thread) return hour;
  final day = switch (days) {
    0 => context.words.today,
    1 => context.words.yesterday,
    >= 2 && < 7 => DateFormat.EEEE(locale).format(time),
    _ => DateFormat.MMMd(locale).format(time),
  };
  return thread ? '$day  $hour' : day;
}
