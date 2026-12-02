import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/art/character.dart';
import 'package:kiyo/features/home/home_page.dart';
import 'package:kiyo/l10n/app_localizations.dart';

import '../../app/app_harness.dart';
import '../../support/core_fakes.dart';
import '../../support/fakes.dart';
import '../../ui/ui_harness.dart' show loadFonts;

void main() {
  setUpAll(loadFonts);
  final tamil = lookupAppLocalizations(const Locale('ta'));
  final english = lookupAppLocalizations(const Locale('en'));

  Future<Screens> welcome(WidgetTester tester, {FakeReminder? reminder, double textScale = 1}) async {
    phoneView(tester, textScale: textScale);
    holdStill(tester);
    final screens = Screens(store: FakeSettingsStore(welcomed: false), reminder: reminder);
    await tester.pumpWidget(screens.build(at: '/welcome'));
    await tester.pumpAndSettle();
    return screens;
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  testWidgets('the cast says hello and offers both languages', (tester) async {
    await welcome(tester);
    expect(find.text(tamil.welcomeTitle), findsOneWidget);
    expect(find.text(tamil.languageTamil), findsOneWidget);
    expect(find.text(tamil.languageEnglish), findsOneWidget);
    expect(find.byType(KiyoCharacter), findsNWidgets(3));
  });

  testWidgets('picking English switches the app and asks for the reminder', (tester) async {
    final screens = await welcome(tester);
    await tapText(tester, tamil.languageEnglish);
    expect(screens.store.language, 'en');
    expect(find.text(english.welcomeReminderTitle), findsOneWidget);
    expect(find.text('8:00 AM'), findsOneWidget);
  });

  testWidgets('picking Tamil keeps Tamil', (tester) async {
    final screens = await welcome(tester);
    await tapText(tester, tamil.languageTamil);
    expect(screens.store.language, 'ta');
    expect(find.text(tamil.welcomeReminderTitle), findsOneWidget);
  });

  testWidgets('a reminder the learner allows is set, and Home follows', (tester) async {
    final reminder = WordsReminder();
    final screens = await welcome(tester, reminder: reminder);
    await tapText(tester, tamil.languageTamil);
    await tapText(tester, tamil.welcomeRemind);
    expect((reminder.minutes, screens.store.reminder, screens.store.welcomed), (480, 480, true));
    expect((reminder.title, reminder.body), (tamil.reminderNotificationTitle, tamil.reminderNotificationBody));
    expect(screens.location, '/');
    expect(find.byType(HomePage), findsOneWidget);
  });

  testWidgets('a refused reminder still finishes, and says where to turn it on', (tester) async {
    final screens = await welcome(tester, reminder: FakeReminder(allowed: false));
    await tapText(tester, tamil.languageEnglish);
    await tapText(tester, english.welcomeRemind);
    expect((screens.store.reminder, screens.store.welcomed), (null, true));
    expect(find.text(english.welcomeReminderOff), findsOneWidget);
    expect(find.byType(HomePage), findsOneWidget);
  });

  testWidgets('skipping the reminder goes straight Home', (tester) async {
    final reminder = FakeReminder();
    final screens = await welcome(tester, reminder: reminder);
    await tapText(tester, tamil.languageTamil);
    await tapText(tester, tamil.welcomeSkip);
    expect((reminder.minutes, screens.store.reminder, screens.store.welcomed), (null, null, true));
    expect(find.byType(HomePage), findsOneWidget);
  });

  testWidgets('picking a language gives a reminder already set the new words', (tester) async {
    phoneView(tester);
    holdStill(tester);
    final reminder = WordsReminder();
    final screens = Screens(
      store: FakeSettingsStore(welcomed: false, reminder: 8 * 60),
      reminder: reminder,
    );
    await tester.pumpWidget(screens.build(at: '/welcome'));
    await tester.pumpAndSettle();
    await tapText(tester, tamil.languageEnglish);
    expect(
      (reminder.minutes, reminder.title, reminder.body),
      (480, english.reminderNotificationTitle, english.reminderNotificationBody),
    );
  });

  testWidgets('back from the reminder returns to the languages', (tester) async {
    await welcome(tester);
    await tapText(tester, tamil.languageTamil);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text(tamil.welcomeLanguage), findsOneWidget);
    expect(find.text(tamil.welcomeReminderTitle), findsNothing);
  });

  testWidgets('the time opens the picker; cancel keeps it', (tester) async {
    await welcome(tester);
    await tapText(tester, tamil.languageEnglish);
    await tapText(tester, '8:00 AM');
    expect(find.byType(TimePickerDialog), findsOneWidget);
    await tester.tap(
      find.text(MaterialLocalizations.of(tester.element(find.byType(TimePickerDialog))).cancelButtonLabel),
    );
    await tester.pumpAndSettle();
    expect(find.text('8:00 AM'), findsOneWidget);
  });

  for (final language in ['ta', 'en']) {
    testWidgets('both steps fit with double text, picking $language', (tester) async {
      await welcome(tester, textScale: 2);
      expect(tester.takeException(), isNull);
      final l10n = lookupAppLocalizations(Locale(language));
      await tapText(tester, language == 'ta' ? tamil.languageTamil : tamil.languageEnglish);
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text(l10n.welcomeSkip));
      expect(tester.takeException(), isNull);
    });
  }
}
