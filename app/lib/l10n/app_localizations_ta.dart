// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Tamil (`ta`).
class AppLocalizationsTa extends AppLocalizations {
  AppLocalizationsTa([String locale = 'ta']) : super(locale);

  @override
  String get appTitle => 'Kiyo';

  @override
  String get homeHeadline => 'அன்றாடச் சிங்களம் கற்போம்';

  @override
  String get homeSoon => 'பாடங்கள் விரைவில் வருகின்றன.';

  @override
  String get settingsTitle => 'அமைப்புகள்';

  @override
  String get settingsLanguage => 'மொழி';

  @override
  String get languageTamil => 'தமிழ்';

  @override
  String get languageEnglish => 'English';

  @override
  String get settingsSound => 'ஒலி விளைவுகள்';

  @override
  String get settingsVibration => 'அதிர்வு';

  @override
  String settingsVersion(String version) {
    return 'பதிப்பு $version';
  }

  @override
  String get settingsLocalBuild => 'உள்ளூர்ப் பதிப்பு';

  @override
  String get settingsCheckUpdates => 'புதுப்பிப்பைச் சரிபார்';

  @override
  String updateReady(String version) {
    return 'Kiyo $version தயார்';
  }

  @override
  String get updateAction => 'புதுப்பி';

  @override
  String get updateDismiss => 'பிறகு';

  @override
  String get updateLatest => 'சமீபத்திய பதிப்பு உங்களிடம் உள்ளது';

  @override
  String get updateFailed => 'புதுப்பிப்பைச் சரிபார்க்க முடியவில்லை';

  @override
  String get m4CoreSlot => '';

  @override
  String get m4PlayerSlot => '';

  @override
  String homeUnit(int number) {
    return 'பிரிவு $number';
  }

  @override
  String get unitFirstWords => 'முதல் சொற்கள்';

  @override
  String homeLesson(int number) {
    return 'பாடம் $number';
  }

  @override
  String homePhrases(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count சொற்றொடர்கள்', one: '1 சொற்றொடர்');
    return '$_temp0';
  }

  @override
  String get homeStart => 'தொடங்கு';

  @override
  String get homeReview => 'மீட்டல் நேரம்';

  @override
  String homeStreak(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'தொடர்ந்து $count நாட்கள்',
      one: 'தொடர்ந்து 1 நாள்',
    );
    return '$_temp0';
  }

  @override
  String homeGoal(int done, int goal) {
    return 'இன்றைய இலக்கு: $done/$goal';
  }

  @override
  String get homeFailed => 'பாடங்களைத் திறக்க முடியவில்லை';

  @override
  String get homeRetry => 'மீண்டும் முயற்சி';

  @override
  String get welcomeTitle => 'வணக்கம்! சிங்களம் கற்போமா?';

  @override
  String get welcomeLanguage => 'உங்கள் மொழி';

  @override
  String get welcomeReminderTitle => 'எப்போது நினைவூட்டட்டும்?';

  @override
  String get welcomeRemind => 'நினைவூட்டு';

  @override
  String get welcomeSkip => 'இப்போது வேண்டாம்';

  @override
  String get welcomeReminderOff => 'இப்போதைக்கு நினைவூட்டல் இல்லை. அமைப்புகளில் இயக்கலாம்.';

  @override
  String get reminderNotificationTitle => 'சிங்களம் கற்கும் நேரம்';

  @override
  String get reminderNotificationBody => 'இன்று ஐந்து நிமிடம் சிங்களம் படிப்போமா?';

  @override
  String get settingsGoal => 'தினசரி இலக்கு';

  @override
  String get settingsGoalHint => 'ஒரு நாளுக்குப் பாடங்கள் அல்லது மீட்டல்கள்';

  @override
  String get settingsReminder => 'தினசரி நினைவூட்டல்';

  @override
  String get settingsReminderTime => 'நினைவூட்டல் நேரம்';

  @override
  String get settingsReminderBlocked => 'Kiyo-வுக்கு அறிவிப்புகள் அணைக்கப்பட்டுள்ளன';

  @override
  String get m4HomeSlot => '';
}
