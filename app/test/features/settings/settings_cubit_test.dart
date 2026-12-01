import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/features/settings/cubit/settings_cubit.dart';

import '../../support/fakes.dart';

void main() {
  test('starts in Tamil', () {
    expect(SettingsCubit(FakeSettingsStore()).state, const Locale('ta'));
  });

  test('remembers the language', () async {
    final store = FakeSettingsStore();
    await SettingsCubit(store).setLanguage('en');
    expect(store.language, 'en');
    expect(SettingsCubit(store).state, const Locale('en'));
  });

  test('ignores a language it does not offer', () {
    expect(SettingsCubit(FakeSettingsStore(language: 'fr')).state, const Locale('ta'));
  });
}
