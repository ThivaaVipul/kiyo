import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:kiyo/core/reminder/reminder.dart';
import 'package:kiyo/core/settings/settings_store.dart';

class DailySettings extends Equatable {
  const DailySettings({required this.goal, this.reminder});

  /// Sessions a day that fill the goal ring.
  final int goal;

  /// The reminder's time in minutes after midnight; null when it is off.
  final int? reminder;

  @override
  List<Object?> get props => [goal, reminder];
}

/// The daily rhythm: the goal and the one reminder.
class DailySettingsCubit extends Cubit<DailySettings> {
  DailySettingsCubit({required this._store, required this._reminder})
    : super(DailySettings(goal: _store.dailyGoal, reminder: _store.reminder));

  final SettingsStore _store;
  final Reminder _reminder;

  static const goals = [1, 2, 3];

  /// Where a new reminder starts: the morning bus to class or work.
  static const defaultReminder = 8 * 60;

  Future<void> setGoal(int sessions) async {
    emit(DailySettings(goal: sessions, reminder: state.reminder));
    await _store.setDailyGoal(sessions);
  }

  /// Turns the reminder on at [minutes], or moves it there. False when the learner refuses notifications (or the
  /// phone can't schedule it), which leaves it as it was.
  Future<bool> setReminder(int minutes, {required String title, required String body}) async {
    try {
      if (!await _reminder.schedule(minutes, title: title, body: body)) return false;
    } on Exception {
      return false;
    }
    emit(DailySettings(goal: state.goal, reminder: minutes));
    await _store.setReminder(minutes);
    return true;
  }

  Future<void> turnOffReminder() async {
    emit(DailySettings(goal: state.goal));
    await _reminder.cancel();
    await _store.setReminder(null);
  }

  /// Schedules the reminder again in another language's words; it is off if notifications were turned off since.
  Future<void> relabel({required String title, required String body}) async {
    final minutes = state.reminder;
    if (minutes == null) return;
    try {
      if (!await _reminder.schedule(minutes, title: title, body: body)) await turnOffReminder();
    } on Exception {
      // The old words keep ringing.
    }
  }
}
