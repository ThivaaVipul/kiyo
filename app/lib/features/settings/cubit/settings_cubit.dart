import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:kiyo/core/settings/settings_store.dart';

/// The app's language. Tamil first; English is the switch.
class SettingsCubit extends Cubit<Locale> {
  SettingsCubit(this._store) : super(Locale(_supported(_store.language)));

  final SettingsStore _store;

  /// The store behind every setting, for the Settings page's other switches.
  SettingsStore get store => _store;

  static const languages = ['ta', 'en'];

  static String _supported(String? code) => languages.contains(code) ? code! : languages.first;

  Future<void> setLanguage(String code) async {
    final language = _supported(code);
    emit(Locale(language));
    await _store.setLanguage(language);
  }
}
