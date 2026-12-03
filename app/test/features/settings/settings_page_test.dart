import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/core/reminder/reminder.dart';
import 'package:kiyo/features/settings/cubit/settings_cubit.dart';
import 'package:kiyo/features/settings/settings_page.dart';
import 'package:kiyo/features/update/cubit/update_cubit.dart';
import 'package:kiyo/l10n/app_localizations.dart';

import '../../app/app_harness.dart';
import '../../support/core_fakes.dart';
import '../../support/fakes.dart';

void main() {
  final tamil = lookupAppLocalizations(const Locale('ta'));
  final english = lookupAppLocalizations(const Locale('en'));

  Widget page(FakeSettingsStore store, {FakeReminder? reminder}) => RepositoryProvider<Reminder>.value(
    value: reminder ?? FakeReminder(),
    child: MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => SettingsCubit(store)),
        BlocProvider(
          create: (_) => UpdateCubit(
            source: FakeUpdateSource(),
            downloads: FakeApkDownloads(),
            installer: FakeApkInstaller(),
            store: store,
            installed: 1000,
            enabled: false,
          ),
        ),
      ],
      child: BlocBuilder<SettingsCubit, Locale>(
        builder: (context, locale) => MaterialApp(
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const SettingsPage(),
        ),
      ),
    ),
  );

  bool isOn(WidgetTester tester, String title) =>
      tester.widget<SwitchListTile>(find.widgetWithText(SwitchListTile, title)).value;

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  for (final language in SettingsCubit.languages) {
    final l10n = lookupAppLocalizations(Locale(language));

    testWidgets('shows and flips the sound and vibration switches in $language', (tester) async {
      final store = FakeSettingsStore(language: language);
      await tester.pumpWidget(page(store));
      await tester.pumpAndSettle();
      expect(isOn(tester, l10n.settingsSound), isTrue);
      expect(isOn(tester, l10n.settingsVibration), isTrue);

      await tapText(tester, l10n.settingsSound);
      expect(isOn(tester, l10n.settingsSound), isFalse);
      expect((store.sound, store.vibration), (false, true));

      await tapText(tester, l10n.settingsVibration);
      expect(isOn(tester, l10n.settingsVibration), isFalse);
      expect((store.sound, store.vibration), (false, false));
    });

    testWidgets('flips Speaking practice in $language', (tester) async {
      final store = FakeSettingsStore(language: language);
      await tester.pumpWidget(page(store));
      await tester.pumpAndSettle();
      expect(isOn(tester, l10n.settingsSpeaking), isTrue);
      await tapText(tester, l10n.settingsSpeaking);
      expect(isOn(tester, l10n.settingsSpeaking), isFalse);
      expect(store.speaking, isFalse);
      await tapText(tester, l10n.settingsSpeaking);
      expect(store.speaking, isTrue);
    });
  }

  testWidgets('opens with the saved switches', (tester) async {
    await tester.pumpWidget(page(FakeSettingsStore(vibration: false, speaking: false)));
    await tester.pumpAndSettle();
    expect(isOn(tester, tamil.settingsSound), isTrue);
    expect(isOn(tester, tamil.settingsVibration), isFalse);
    expect(isOn(tester, tamil.settingsSpeaking), isFalse);
    expect(isOn(tester, tamil.settingsReminder), isFalse);
  });

  testWidgets('sets the daily goal', (tester) async {
    final store = FakeSettingsStore();
    await tester.pumpWidget(page(store));
    await tester.pumpAndSettle();
    expect(tester.widget<SegmentedButton<int>>(find.byType(SegmentedButton<int>)).selected, {1});
    await tapText(tester, '3');
    expect(store.dailyGoal, 3);
    expect(tester.widget<SegmentedButton<int>>(find.byType(SegmentedButton<int>)).selected, {3});
  });

  testWidgets('turns the reminder on at 8 in the morning, and off again', (tester) async {
    final store = FakeSettingsStore(language: 'en');
    final reminder = WordsReminder();
    await tester.pumpWidget(page(store, reminder: reminder));
    await tester.pumpAndSettle();
    expect(find.text('8:00 AM'), findsNothing);

    await tapText(tester, english.settingsReminder);
    expect(isOn(tester, english.settingsReminder), isTrue);
    expect((store.reminder, reminder.minutes, reminder.title), (480, 480, english.reminderNotificationTitle));
    expect(find.text('8:00 AM'), findsOneWidget);

    await tapText(tester, english.settingsReminder);
    expect(isOn(tester, english.settingsReminder), isFalse);
    expect((store.reminder, reminder.minutes), (null, null));
    expect(find.text('8:00 AM'), findsNothing);
  });

  testWidgets('says so when notifications are blocked, and stays off', (tester) async {
    final store = FakeSettingsStore();
    await tester.pumpWidget(page(store, reminder: FakeReminder(allowed: false)));
    await tester.pumpAndSettle();
    await tapText(tester, tamil.settingsReminder);
    expect(isOn(tester, tamil.settingsReminder), isFalse);
    expect(store.reminder, isNull);
    expect(find.text(tamil.settingsReminderBlocked), findsOneWidget);
  });

  testWidgets('moves the reminder to a time typed in the picker', (tester) async {
    final store = FakeSettingsStore(language: 'en', reminder: 8 * 60);
    final reminder = FakeReminder()..minutes = 8 * 60;
    await tester.pumpWidget(page(store, reminder: reminder));
    await tester.pumpAndSettle();
    await tapText(tester, '8:00 AM');
    await tester.tap(find.byIcon(Icons.keyboard_outlined));
    await tester.pumpAndSettle();
    final fields = find.descendant(of: find.byType(TimePickerDialog), matching: find.byType(TextField));
    await tester.enterText(fields.first, '9');
    await tester.enterText(fields.last, '30');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect((store.reminder, reminder.minutes), (570, 570));
    expect(find.text('9:30 AM'), findsOneWidget);
  });

  testWidgets('a language switch gives a set reminder the new words', (tester) async {
    final reminder = WordsReminder();
    await tester.pumpWidget(page(FakeSettingsStore(reminder: 8 * 60), reminder: reminder));
    await tester.pumpAndSettle();
    await tapText(tester, english.languageEnglish);
    expect(
      (reminder.minutes, reminder.title, reminder.body),
      (480, english.reminderNotificationTitle, english.reminderNotificationBody),
    );
    expect(find.text(english.settingsReminder), findsOneWidget);
  });

  for (final language in SettingsCubit.languages) {
    testWidgets('fits at double text size in $language, with the reminder on', (tester) async {
      tester.view.physicalSize = const Size(720, 1280);
      tester.view.devicePixelRatio = 2;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(page(FakeSettingsStore(language: language, reminder: 8 * 60)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final l10n = lookupAppLocalizations(Locale(language));
      await tester.scrollUntilVisible(
        find.text(l10n.settingsVibration),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
