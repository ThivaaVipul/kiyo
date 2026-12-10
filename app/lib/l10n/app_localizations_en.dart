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
  String updateSize(int megabytes) {
    return '$megabytes MB';
  }

  @override
  String get updateAction => 'Update';

  @override
  String get updateDismiss => 'Not now';

  @override
  String updateDownloading(String version) {
    return 'Downloading Kiyo $version';
  }

  @override
  String get updateCancel => 'Cancel';

  @override
  String updateInstallReady(String version) {
    return 'Kiyo $version is ready to install';
  }

  @override
  String get updateInstall => 'Install';

  @override
  String get updateDownloadFailed => 'Couldn\'t download the update';

  @override
  String get updateRetry => 'Try again';

  @override
  String get updateReleasePage => 'Open the download page';

  @override
  String get updateLatest => 'You have the latest version';

  @override
  String get updateFailed => 'Couldn\'t check for updates';

  @override
  String get lessonPlay => 'Play';

  @override
  String get lessonSlow => 'Slow';

  @override
  String get lessonContinue => 'Continue';

  @override
  String get lessonDone => 'Lesson done!';

  @override
  String lessonLearned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count phrases learned',
      one: '1 phrase learned',
    );
    return '$_temp0';
  }

  @override
  String lessonStreak(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count days', one: '1 day');
    return '$_temp0';
  }

  @override
  String get lessonReport => 'Report a mistake';

  @override
  String get lessonReportPrompt => 'What\'s wrong?';

  @override
  String get lessonReportNoEmail => 'No email app opened';

  @override
  String get lessonFailed => 'Couldn\'t open this lesson';

  @override
  String get lessonBack => 'Back';

  @override
  String get reviewDone => 'Review done!';

  @override
  String reviewReviewed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count phrases reviewed',
      one: '1 phrase reviewed',
    );
    return '$_temp0';
  }

  @override
  String get reviewNothingDue => 'Nothing to review right now';

  @override
  String get practicePickMeaning => 'Listen and pick the meaning';

  @override
  String get practiceBuild => 'Build the sentence';

  @override
  String get practicePickReply => 'Pick the reply';

  @override
  String get practiceCheck => 'Check';

  @override
  String get practiceRight => 'Correct!';

  @override
  String get practiceAnswer => 'Correct answer';

  @override
  String homeUnit(int number) {
    return 'Unit $number';
  }

  @override
  String get unitFirstWords => 'First words';

  @override
  String get unitGettingAround => 'Getting around';

  @override
  String get unitShopsAndFood => 'Shops and food';

  @override
  String get unitStudyAndWork => 'Study and work';

  @override
  String get unitLivingThere => 'Living there';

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
  String homeLetterSet(int number) {
    return 'Letters $number';
  }

  @override
  String homeLetters(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count letters', one: '1 letter');
    return '$_temp0';
  }

  @override
  String lettersLearned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count letters learned',
      one: '1 letter learned',
    );
    return '$_temp0';
  }

  @override
  String get practicePickLetter => 'What sound does this letter make?';

  @override
  String get practiceReadSign => 'What does the sign say?';

  @override
  String get signBus => 'Bus board';

  @override
  String get signStreet => 'Street name board';

  @override
  String get signShop => 'Shop sign';

  @override
  String get signOffice => 'Office board';

  @override
  String get signNotice => 'Notice';

  @override
  String signRoute(String route) {
    return 'Route $route';
  }

  @override
  String get practiceSay => 'Say this';

  @override
  String get practiceSayTap => 'Tap to speak';

  @override
  String get practiceSayStop => 'Stop';

  @override
  String get practiceSayListening => 'Listening...';

  @override
  String get practiceSayAgain => 'Not quite. Try again.';

  @override
  String get practiceSayNothing => 'Didn\'t catch that. Try again.';

  @override
  String get practiceSayGoogle => 'Your voice goes to Google to be checked.';

  @override
  String get practiceSaySkip => 'Can\'t speak now';

  @override
  String get practiceSayMissed => 'Keep practising';

  @override
  String get practiceSayOffline => 'No connection, so no speaking this time';

  @override
  String get practiceSayOff => 'Speaking practice is off. Settings can turn it back on.';

  @override
  String get practiceSayUnavailable => 'Can\'t check your speaking now, so no speaking this time';

  @override
  String practiceSayHeard(String words) {
    return 'Heard: $words';
  }

  @override
  String get settingsSpeaking => 'Speaking practice';
}
