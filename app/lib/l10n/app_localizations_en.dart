// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Kiyo';

  @override
  String get homeHeadline => 'Learn everyday Sinhala';

  @override
  String get homeSoon => 'Lessons are on their way.';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get languageTamil => 'தமிழ்';

  @override
  String get languageEnglish => 'English';

  @override
  String get settingsSound => 'Sound effects';

  @override
  String get settingsVibration => 'Vibration';

  @override
  String settingsVersion(String version) {
    return 'Version $version';
  }

  @override
  String get settingsLocalBuild => 'Local build';

  @override
  String get settingsCheckUpdates => 'Check for updates';

  @override
  String updateReady(String version) {
    return 'Kiyo $version is ready';
  }

  @override
  String get updateAction => 'Update';

  @override
  String get updateDismiss => 'Not now';

  @override
  String get updateLatest => 'You have the latest version';

  @override
  String get updateFailed => 'Couldn\'t check for updates';

  @override
  String get m4CoreSlot => '';

  @override
  String get m4PlayerSlot => '';

  @override
  String homeUnit(int number) {
    return 'Unit $number';
  }

  @override
  String get unitFirstWords => 'First words';

  @override
  String homeLesson(int number) {
    return 'Lesson $number';
  }

  @override
  String homePhrases(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count phrases', one: '1 phrase');
    return '$_temp0';
  }

  @override
  String get homeStart => 'Start';

  @override
  String get homeReview => 'Review time';

  @override
  String homeStreak(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days in a row',
      one: '1 day in a row',
    );
    return '$_temp0';
  }

  @override
  String homeGoal(int done, int goal) {
    return 'Today\'s goal: $done/$goal';
  }

  @override
  String get homeFailed => 'Couldn\'t open the lessons';

  @override
  String get homeRetry => 'Try again';

  @override
  String get welcomeTitle => 'Hello! Let\'s learn Sinhala.';

  @override
  String get welcomeLanguage => 'Your language';

  @override
  String get welcomeReminderTitle => 'When should I remind you?';

  @override
  String get welcomeRemind => 'Remind me';

  @override
  String get welcomeSkip => 'Not now';

  @override
  String get welcomeReminderOff => 'No reminder for now. Turn it on in Settings.';

  @override
  String get reminderNotificationTitle => 'Time for Sinhala';

  @override
  String get reminderNotificationBody => 'Five minutes of Sinhala today?';

  @override
  String get settingsGoal => 'Daily goal';

  @override
  String get settingsGoalHint => 'Lessons or reviews a day';

  @override
  String get settingsReminder => 'Daily reminder';

  @override
  String get settingsReminderTime => 'Reminder time';

  @override
  String get settingsReminderBlocked => 'Notifications are off for Kiyo';

  @override
  String get m4HomeSlot => '';
}
