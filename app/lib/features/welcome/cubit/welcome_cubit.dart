import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:kiyo/core/reminder/reminder.dart';
import 'package:kiyo/core/settings/settings_store.dart';
import 'package:kiyo/features/settings/cubit/daily_settings_cubit.dart';

/// First the hello and the language, then the reminder.
enum WelcomeStep { hello, reminder }

class WelcomeState extends Equatable {
  const WelcomeState({
    this.step = WelcomeStep.hello,
    this.time = DailySettingsCubit.defaultReminder,
    this.busy = false,
  });

  final WelcomeStep step;

  /// The reminder time on offer, in minutes after midnight.
  final int time;

  /// Finishing; the buttons wait.
  final bool busy;

  WelcomeState copyWith({WelcomeStep? step, int? time, bool? busy}) =>
      WelcomeState(step: step ?? this.step, time: time ?? this.time, busy: busy ?? this.busy);

  @override
  List<Object?> get props => [step, time, busy];
}

/// The first open, once: the language (through the SettingsCubit), then the reminder or not, then Home for good.
class WelcomeCubit extends Cubit<WelcomeState> {
  WelcomeCubit({required this._settings, required this._reminder}) : super(const WelcomeState());

  final SettingsStore _settings;
  final Reminder _reminder;

  void next() => emit(state.copyWith(step: WelcomeStep.reminder));

  void back() => emit(state.copyWith(step: WelcomeStep.hello));

  void setTime(int minutes) => emit(state.copyWith(time: minutes));

  /// A reminder already set speaks the language it was set in: after a language switch it is scheduled again in the
  /// new words, or dropped if notifications were blocked since.
  Future<void> relabel({required String title, required String body}) async {
    final minutes = _settings.reminder;
    if (minutes == null) return;
    try {
      if (!await _reminder.schedule(minutes, title: title, body: body)) await _settings.setReminder(null);
    } on Exception {
      // The old words keep ringing; the welcome goes on.
    }
  }

  /// Sets the daily reminder and finishes. False when the learner refuses notifications: the welcome still finishes,
  /// without a reminder.
  Future<bool> remind({required String title, required String body}) async {
    emit(state.copyWith(busy: true));
    bool allowed;
    try {
      allowed = await _reminder.schedule(state.time, title: title, body: body);
    } on Exception {
      // A first open never gets stuck on the reminder.
      allowed = false;
    }
    if (allowed) await _settings.setReminder(state.time);
    await _settings.setWelcomed(true);
    return allowed;
  }

  Future<void> skip() async {
    emit(state.copyWith(busy: true));
    await _settings.setWelcomed(true);
  }
}
