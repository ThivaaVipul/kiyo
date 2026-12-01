import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:kiyo/core/settings/settings_store.dart';

class FeedbackSettings extends Equatable {
  const FeedbackSettings({required this.sound, required this.vibration});

  final bool sound;
  final bool vibration;

  @override
  List<Object?> get props => [sound, vibration];
}

/// The sound and vibration switches. The feedback player reads them from the store when it plays.
class FeedbackSettingsCubit extends Cubit<FeedbackSettings> {
  FeedbackSettingsCubit(this._store) : super(FeedbackSettings(sound: _store.sound, vibration: _store.vibration));

  final SettingsStore _store;

  Future<void> setSound(bool on) async {
    emit(FeedbackSettings(sound: on, vibration: state.vibration));
    await _store.setSound(on);
  }

  Future<void> setVibration(bool on) async {
    emit(FeedbackSettings(sound: state.sound, vibration: on));
    await _store.setVibration(on);
  }
}
