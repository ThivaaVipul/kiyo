import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/features/settings/cubit/feedback_settings_cubit.dart';

import '../../support/fakes.dart';

void main() {
  test('starts with sound and vibration on', () {
    expect(FeedbackSettingsCubit(FakeSettingsStore()).state, const FeedbackSettings(sound: true, vibration: true));
  });

  test('remembers the sound switch', () async {
    final store = FakeSettingsStore();
    final cubit = FeedbackSettingsCubit(store);
    await cubit.setSound(false);
    expect(cubit.state, const FeedbackSettings(sound: false, vibration: true));
    expect(store.sound, isFalse);
    expect(FeedbackSettingsCubit(store).state, const FeedbackSettings(sound: false, vibration: true));
  });

  test('remembers the vibration switch', () async {
    final store = FakeSettingsStore();
    final cubit = FeedbackSettingsCubit(store);
    await cubit.setVibration(false);
    expect(store.vibration, isFalse);
    expect(FeedbackSettingsCubit(store).state, const FeedbackSettings(sound: true, vibration: false));
    await cubit.setVibration(true);
    expect(FeedbackSettingsCubit(store).state, const FeedbackSettings(sound: true, vibration: true));
  });
}
