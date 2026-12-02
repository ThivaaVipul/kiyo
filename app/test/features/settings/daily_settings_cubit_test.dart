import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/features/settings/cubit/daily_settings_cubit.dart';

import '../../app/app_harness.dart';
import '../../support/core_fakes.dart';
import '../../support/fakes.dart';

class _FailingReminder extends FakeReminder {
  @override
  Future<bool> schedule(int minutes, {required String title, required String body}) async =>
      throw Exception('no notifications here');
}

void main() {
  test('starts from the saved goal and reminder', () {
    final cubit = DailySettingsCubit(
      store: FakeSettingsStore(dailyGoal: 3, reminder: 19 * 60),
      reminder: FakeReminder(),
    );
    expect(cubit.state, const DailySettings(goal: 3, reminder: 19 * 60));
  });

  test('saves the goal', () async {
    final store = FakeSettingsStore();
    final cubit = DailySettingsCubit(store: store, reminder: FakeReminder());
    await cubit.setGoal(2);
    expect(cubit.state.goal, 2);
    expect(store.dailyGoal, 2);
  });

  test('schedules and saves the reminder when allowed', () async {
    final store = FakeSettingsStore();
    final reminder = WordsReminder();
    final cubit = DailySettingsCubit(store: store, reminder: reminder);
    expect(await cubit.setReminder(7 * 60 + 30, title: 'title', body: 'body'), isTrue);
    expect(cubit.state.reminder, 7 * 60 + 30);
    expect((store.reminder, reminder.minutes, reminder.title, reminder.body), (450, 450, 'title', 'body'));
  });

  test('stays off when notifications are refused', () async {
    final store = FakeSettingsStore();
    final cubit = DailySettingsCubit(store: store, reminder: FakeReminder(allowed: false));
    expect(await cubit.setReminder(8 * 60, title: 'title', body: 'body'), isFalse);
    expect(cubit.state.reminder, isNull);
    expect(store.reminder, isNull);
  });

  test('turns the reminder off', () async {
    final store = FakeSettingsStore(reminder: 8 * 60);
    final reminder = FakeReminder()..minutes = 8 * 60;
    final cubit = DailySettingsCubit(store: store, reminder: reminder);
    await cubit.turnOffReminder();
    expect((cubit.state.reminder, store.reminder, reminder.minutes), (null, null, null));
  });

  test('schedules a set reminder again in new words', () async {
    final reminder = WordsReminder();
    final cubit = DailySettingsCubit(
      store: FakeSettingsStore(reminder: 8 * 60),
      reminder: reminder,
    );
    await cubit.relabel(title: 'new title', body: 'new body');
    expect((reminder.minutes, reminder.title, reminder.body), (480, 'new title', 'new body'));
  });

  test('relabel leaves a reminder that is off alone, and turns one off whose notifications were blocked', () async {
    final off = WordsReminder();
    await DailySettingsCubit(store: FakeSettingsStore(), reminder: off).relabel(title: 't', body: 'b');
    expect(off.title, isNull);

    final store = FakeSettingsStore(reminder: 8 * 60);
    final blocked = DailySettingsCubit(store: store, reminder: FakeReminder(allowed: false));
    await blocked.relabel(title: 't', body: 'b');
    expect((blocked.state.reminder, store.reminder), (null, null));
  });

  test('a reminder the phone cannot schedule stays as it was', () async {
    final off = FakeSettingsStore();
    final cubit = DailySettingsCubit(store: off, reminder: _FailingReminder());
    expect(await cubit.setReminder(8 * 60, title: 't', body: 'b'), isFalse);
    expect((cubit.state.reminder, off.reminder), (null, null));

    final on = FakeSettingsStore(reminder: 8 * 60);
    final set = DailySettingsCubit(store: on, reminder: _FailingReminder());
    await set.relabel(title: 't', body: 'b');
    expect((set.state.reminder, on.reminder), (480, 480));
  });
}
