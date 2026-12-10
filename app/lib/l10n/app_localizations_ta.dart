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
  String updateSize(int megabytes) {
    return '$megabytes MB';
  }

  @override
  String get updateAction => 'புதுப்பி';

  @override
  String get updateDismiss => 'பிறகு';

  @override
  String updateDownloading(String version) {
    return 'Kiyo $version பதிவிறக்கப்படுகிறது';
  }

  @override
  String get updateCancel => 'நிறுத்து';

  @override
  String updateInstallReady(String version) {
    return 'Kiyo $version நிறுவத் தயார்';
  }

  @override
  String get updateInstall => 'நிறுவு';

  @override
  String get updateDownloadFailed => 'புதுப்பிப்பைப் பதிவிறக்க முடியவில்லை';

  @override
  String get updateRetry => 'மீண்டும் முயற்சி';

  @override
  String get updateReleasePage => 'பதிவிறக்கப் பக்கத்தைத் திற';

  @override
  String get updateLatest => 'சமீபத்திய பதிப்பு உங்களிடம் உள்ளது';

  @override
  String get updateFailed => 'புதுப்பிப்பைச் சரிபார்க்க முடியவில்லை';

  @override
  String get lessonPlay => 'கேள்';

  @override
  String get lessonSlow => 'மெதுவாக';

  @override
  String get lessonContinue => 'தொடரவும்';

  @override
  String get lessonDone => 'பாடம் முடிந்தது!';

  @override
  String lessonLearned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count சொற்றொடர்கள் கற்றீர்கள்',
      one: '1 சொற்றொடர் கற்றீர்கள்',
    );
    return '$_temp0';
  }

  @override
  String lessonStreak(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count நாட்கள்', one: '1 நாள்');
    return '$_temp0';
  }

  @override
  String get lessonReport => 'பிழையை அறிவிக்கவும்';

  @override
  String get lessonReportPrompt => 'என்ன பிழை?';

  @override
  String get lessonReportNoEmail => 'மின்னஞ்சல் செயலி எதுவும் திறக்கவில்லை';

  @override
  String get lessonFailed => 'இந்தப் பாடத்தைத் திறக்க முடியவில்லை';

  @override
  String get lessonBack => 'பின்செல்';

  @override
  String get reviewDone => 'மீட்டல் முடிந்தது!';

  @override
  String reviewReviewed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count சொற்றொடர்களை மீட்டீர்கள்',
      one: '1 சொற்றொடரை மீட்டீர்கள்',
    );
    return '$_temp0';
  }

  @override
  String get reviewNothingDue => 'இப்போது மீட்டுவதற்கு எதுவும் இல்லை';

  @override
  String get practicePickMeaning => 'கேட்டு, பொருளைத் தெரிவு செய்யுங்கள்';

  @override
  String get practiceBuild => 'வசனத்தை அமையுங்கள்';

  @override
  String get practicePickReply => 'பதிலைத் தெரிவு செய்யுங்கள்';

  @override
  String get practiceCheck => 'சரிபார்';

  @override
  String get practiceRight => 'சரி!';

  @override
  String get practiceAnswer => 'சரியான பதில்';

  @override
  String homeUnit(int number) {
    return 'பிரிவு $number';
  }

  @override
  String get unitFirstWords => 'முதல் சொற்கள்';

  @override
  String get unitGettingAround => 'பயணம்';

  @override
  String get unitShopsAndFood => 'கடைகளும் உணவும்';

  @override
  String get unitStudyAndWork => 'படிப்பும் வேலையும்';

  @override
  String get unitLivingThere => 'புதிய ஊரில்';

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
  String homeLetterSet(int number) {
    return 'எழுத்துகள் $number';
  }

  @override
  String homeLetters(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '$count எழுத்துகள்', one: '1 எழுத்து');
    return '$_temp0';
  }

  @override
  String lettersLearned(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count எழுத்துகள் கற்றீர்கள்',
      one: '1 எழுத்து கற்றீர்கள்',
    );
    return '$_temp0';
  }

  @override
  String get practicePickLetter => 'இதே ஒலியுள்ள தமிழ் எழுத்து எது?';

  @override
  String get practiceReadSign => 'பலகையில் என்ன எழுதியிருக்கிறது?';

  @override
  String get signBus => 'பஸ் பலகை';

  @override
  String get signStreet => 'வீதிப் பெயர்ப் பலகை';

  @override
  String get signShop => 'கடைப் பெயர்ப் பலகை';

  @override
  String get signOffice => 'அலுவலகப் பலகை';

  @override
  String get signNotice => 'அறிவித்தல்';

  @override
  String signRoute(String route) {
    return 'வழி இலக்கம் $route';
  }

  @override
  String get practiceSay => 'இதைச் சொல்லுங்கள்';

  @override
  String get practiceSayTap => 'தட்டிப் பேசுங்கள்';

  @override
  String get practiceSayStop => 'நிறுத்து';

  @override
  String get practiceSayListening => 'கேட்கிறது...';

  @override
  String get practiceSayAgain => 'சரியாக இல்லை. மீண்டும் சொல்லுங்கள்.';

  @override
  String get practiceSayNothing => 'கேட்கவில்லை. மீண்டும் சொல்லுங்கள்.';

  @override
  String get practiceSayGoogle => 'சரிபார்க்க உங்கள் குரல் Google-க்குச் செல்லும்.';

  @override
  String get practiceSaySkip => 'இப்போது பேச முடியாது';

  @override
  String get practiceSayMissed => 'தொடர்ந்து பயிற்சி செய்யுங்கள்';

  @override
  String get practiceSayOffline => 'இணைப்பு இல்லை, இம்முறை பேசும் பயிற்சி இல்லை';

  @override
  String get practiceSayOff => 'பேசும் பயிற்சி அணைக்கப்பட்டது. அமைப்புகளில் மீண்டும் இயக்கலாம்.';

  @override
  String get practiceSayUnavailable => 'இப்போது உங்கள் பேச்சைச் சரிபார்க்க முடியவில்லை, இம்முறை பேசும் பயிற்சி இல்லை';

  @override
  String practiceSayHeard(String words) {
    return 'கேட்டது: $words';
  }

  @override
  String get settingsSpeaking => 'பேசும் பயிற்சி';
}
