import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:kiyo/core/settings/settings_store.dart';

/// The Speaking practice switch. A lesson reads it from the store when it starts.
class SpeakingCubit extends Cubit<bool> {
  SpeakingCubit(this._store) : super(_store.speaking);

  final SettingsStore _store;

  Future<void> set(bool on) async {
    emit(on);
    await _store.setSpeaking(on);
  }
}
