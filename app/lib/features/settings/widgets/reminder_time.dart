import 'package:flutter/material.dart';

/// A reminder time, in minutes after midnight, the way the phone shows times.
String formatReminder(BuildContext context, int minutes) => MaterialLocalizations.of(context).formatTimeOfDay(
  TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
  alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
);

/// Asks for a reminder time, starting at [minutes]; null when the learner cancels.
Future<int?> pickReminder(BuildContext context, int minutes) async {
  final picked = await showTimePicker(
    context: context,
    initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
  );
  return picked == null ? null : picked.hour * 60 + picked.minute;
}
