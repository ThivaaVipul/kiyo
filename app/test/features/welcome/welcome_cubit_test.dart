import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/features/settings/cubit/daily_settings_cubit.dart';
import 'package:kiyo/features/welcome/cubit/welcome_cubit.dart';

import '../../app/app_harness.dart';
import '../../support/core_fakes.dart';
import '../../support/fakes.dart';

class _FailingReminder extends FakeReminder {
  @override
  Future<bool> schedule(int minutes, {required String title, required String body}) async =>
      throw Exception('no notifications here');
}

void main() {
  WelcomeCubit cubit(FakeSettingsStore store, FakeReminder reminder) =>
      WelcomeCubit(settings: store, reminder: reminder);

  test('starts at the hello with the usual reminder time, and steps on and back', () {
    final welcome = cubit(FakeSettingsStore(welcomed: false), FakeReminder());
    expect(welcome.state, const WelcomeState(time: DailySettingsCubit.defaultReminder));
    welcome.next();
    expect(welcome.state.step, WelcomeStep.reminder);
    welcome.setTime(21 * 60);
    expect(welcome.state.time, 21 * 60);
    welcome.back();
    expect(welcome.state.step, WelcomeStep.hello);
  });

  test('sets the reminder and finishes', () async {
    final store = FakeSettingsStore(welcomed: false);
    final reminder = FakeReminder();
    final welcome = cubit(store, reminder)..setTime(7 * 60);
    expect(await welcome.remind(title: 'title', body: 'body'), isTrue);
    expect((reminder.minutes, store.reminder, store.welcomed), (420, 420, true));
  });

  test('finishes without a reminder when notifications are refused, or fail', () async {
    for (final reminder in [FakeReminder(allowed: false), _FailingReminder()]) {
      final store = FakeSettingsStore(welcomed: false);
      expect(await cubit(store, reminder).remind(title: 'title', body: 'body'), isFalse);
      expect((reminder.minutes, store.reminder, store.welcomed), (null, null, true));
    }
  });

  test('skips the reminder and finishes', () async {
    final store = FakeSettingsStore(welcomed: false);
    final reminder = FakeReminder();
    final welcome = cubit(store, reminder);
    await welcome.skip();
    expect(welcome.state.busy, isTrue);
    expect((reminder.minutes, store.reminder, store.welcomed), (null, null, true));
  });

  test('a language switch schedules a set reminder again in the new words', () async {
    final reminder = WordsReminder();
    final store = FakeSettingsStore(welcomed: false, reminder: 8 * 60);
    await cubit(store, reminder).relabel(title: 'new title', body: 'new body');
    expect((reminder.minutes, reminder.title, reminder.body), (480, 'new title', 'new body'));
    expect(store.reminder, 480);
  });

  test('relabel leaves no reminder alone, drops a blocked one, and survives a failure', () async {
    final none = WordsReminder();
    await cubit(FakeSettingsStore(welcomed: false), none).relabel(title: 't', body: 'b');
    expect(none.title, isNull);

    final blocked = FakeSettingsStore(welcomed: false, reminder: 8 * 60);
    await cubit(blocked, FakeReminder(allowed: false)).relabel(title: 't', body: 'b');
    expect(blocked.reminder, isNull);

    final failing = FakeSettingsStore(welcomed: false, reminder: 8 * 60);
    await cubit(failing, _FailingReminder()).relabel(title: 't', body: 'b');
    expect(failing.reminder, 480);
  });
}
