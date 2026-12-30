import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ta.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en'), Locale('ta')];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Kiyo'**
  String get appTitle;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @languageTamil.
  ///
  /// In en, this message translates to:
  /// **'தமிழ்'**
  String get languageTamil;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @settingsSound.
  ///
  /// In en, this message translates to:
  /// **'Sound effects'**
  String get settingsSound;

  /// No description provided for @settingsVibration.
  ///
  /// In en, this message translates to:
  /// **'Vibration'**
  String get settingsVibration;

  /// No description provided for @settingsVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String settingsVersion(String version);

  /// No description provided for @settingsLocalBuild.
  ///
  /// In en, this message translates to:
  /// **'Local build'**
  String get settingsLocalBuild;

  /// No description provided for @settingsCheckUpdates.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get settingsCheckUpdates;

  /// No description provided for @updateReady.
  ///
  /// In en, this message translates to:
  /// **'Kiyo {version} is ready'**
  String updateReady(String version);

  /// No description provided for @updateSize.
  ///
  /// In en, this message translates to:
  /// **'{megabytes} MB'**
  String updateSize(int megabytes);

  /// No description provided for @updateAction.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get updateAction;

  /// No description provided for @updateDismiss.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get updateDismiss;

  /// No description provided for @updateDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading Kiyo {version}'**
  String updateDownloading(String version);

  /// No description provided for @updateCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get updateCancel;

  /// No description provided for @updateInstallReady.
  ///
  /// In en, this message translates to:
  /// **'Kiyo {version} is ready to install'**
  String updateInstallReady(String version);

  /// No description provided for @updateInstall.
  ///
  /// In en, this message translates to:
  /// **'Install'**
  String get updateInstall;

  /// No description provided for @updateDownloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t download the update'**
  String get updateDownloadFailed;

  /// No description provided for @updateRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get updateRetry;

  /// No description provided for @updateReleasePage.
  ///
  /// In en, this message translates to:
  /// **'Open the download page'**
  String get updateReleasePage;

  /// No description provided for @updateLatest.
  ///
  /// In en, this message translates to:
  /// **'You have the latest version'**
  String get updateLatest;

  /// No description provided for @updateFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t check for updates'**
  String get updateFailed;

  /// No description provided for @lessonPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get lessonPlay;

  /// No description provided for @lessonSlow.
  ///
  /// In en, this message translates to:
  /// **'Slow'**
  String get lessonSlow;

  /// No description provided for @lessonContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get lessonContinue;

  /// No description provided for @lessonDone.
  ///
  /// In en, this message translates to:
  /// **'Lesson done!'**
  String get lessonDone;

  /// No description provided for @lessonLearned.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 phrase learned} other{{count} phrases learned}}'**
  String lessonLearned(int count);

  /// No description provided for @lessonStreak.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String lessonStreak(int count);

  /// No description provided for @lessonReport.
  ///
  /// In en, this message translates to:
  /// **'Report a mistake'**
  String get lessonReport;

  /// No description provided for @lessonReportPrompt.
  ///
  /// In en, this message translates to:
  /// **'What\'s wrong?'**
  String get lessonReportPrompt;

  /// No description provided for @lessonReportNoEmail.
  ///
  /// In en, this message translates to:
  /// **'No email app opened'**
  String get lessonReportNoEmail;

  /// No description provided for @lessonFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open this lesson'**
  String get lessonFailed;

  /// No description provided for @lessonBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get lessonBack;

  /// No description provided for @reviewDone.
  ///
  /// In en, this message translates to:
  /// **'Review done!'**
  String get reviewDone;

  /// No description provided for @reviewReviewed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 phrase reviewed} other{{count} phrases reviewed}}'**
  String reviewReviewed(int count);

  /// No description provided for @reviewNothingDue.
  ///
  /// In en, this message translates to:
  /// **'Nothing to review right now'**
  String get reviewNothingDue;

  /// No description provided for @practicePickMeaning.
  ///
  /// In en, this message translates to:
  /// **'Listen and pick the meaning'**
  String get practicePickMeaning;

  /// No description provided for @practiceBuild.
  ///
  /// In en, this message translates to:
  /// **'Build the sentence'**
  String get practiceBuild;

  /// No description provided for @practicePickReply.
  ///
  /// In en, this message translates to:
  /// **'Pick the reply'**
  String get practicePickReply;

  /// No description provided for @practiceCheck.
  ///
  /// In en, this message translates to:
  /// **'Check'**
  String get practiceCheck;

  /// No description provided for @practiceRight.
  ///
  /// In en, this message translates to:
  /// **'Correct!'**
  String get practiceRight;

  /// No description provided for @practiceAnswer.
  ///
  /// In en, this message translates to:
  /// **'Correct answer'**
  String get practiceAnswer;

  /// No description provided for @homeUnit.
  ///
  /// In en, this message translates to:
  /// **'Unit {number}'**
  String homeUnit(int number);

  /// No description provided for @unitFirstWords.
  ///
  /// In en, this message translates to:
  /// **'First words'**
  String get unitFirstWords;

  /// No description provided for @unitGettingAround.
  ///
  /// In en, this message translates to:
  /// **'Getting around'**
  String get unitGettingAround;

  /// No description provided for @unitShopsAndFood.
  ///
  /// In en, this message translates to:
  /// **'Shops and food'**
  String get unitShopsAndFood;

  /// No description provided for @unitStudyAndWork.
  ///
  /// In en, this message translates to:
  /// **'Study and work'**
  String get unitStudyAndWork;

  /// No description provided for @unitLivingThere.
  ///
  /// In en, this message translates to:
  /// **'Living there'**
  String get unitLivingThere;

  /// No description provided for @homeLesson.
  ///
  /// In en, this message translates to:
  /// **'Lesson {number}'**
  String homeLesson(int number);

  /// No description provided for @homePhrases.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 phrase} other{{count} phrases}}'**
  String homePhrases(int count);

  /// No description provided for @homeStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get homeStart;

  /// No description provided for @homeReview.
  ///
  /// In en, this message translates to:
  /// **'Review time'**
  String get homeReview;

  /// No description provided for @homeStreak.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day in a row} other{{count} days in a row}}'**
  String homeStreak(int count);

  /// No description provided for @homeGoal.
  ///
  /// In en, this message translates to:
  /// **'Today\'s goal: {done}/{goal}'**
  String homeGoal(int done, int goal);

  /// No description provided for @homeFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the lessons'**
  String get homeFailed;

  /// No description provided for @homeRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get homeRetry;

  /// No description provided for @welcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Hello! Let\'s learn Sinhala.'**
  String get welcomeTitle;

  /// No description provided for @welcomeLanguage.
  ///
  /// In en, this message translates to:
  /// **'Your language'**
  String get welcomeLanguage;

  /// No description provided for @welcomeReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'When should I remind you?'**
  String get welcomeReminderTitle;

  /// No description provided for @welcomeRemind.
  ///
  /// In en, this message translates to:
  /// **'Remind me'**
  String get welcomeRemind;

  /// No description provided for @welcomeSkip.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get welcomeSkip;

  /// No description provided for @welcomeReminderOff.
  ///
  /// In en, this message translates to:
  /// **'No reminder for now. Turn it on in Settings.'**
  String get welcomeReminderOff;

  /// No description provided for @reminderNotificationTitle.
  ///
  /// In en, this message translates to:
  /// **'Time for Sinhala'**
  String get reminderNotificationTitle;

  /// No description provided for @reminderNotificationBody.
  ///
  /// In en, this message translates to:
  /// **'Five minutes of Sinhala today?'**
  String get reminderNotificationBody;

  /// No description provided for @settingsGoal.
  ///
  /// In en, this message translates to:
  /// **'Daily goal'**
  String get settingsGoal;

  /// No description provided for @settingsGoalHint.
  ///
  /// In en, this message translates to:
  /// **'Lessons or reviews a day'**
  String get settingsGoalHint;

  /// No description provided for @settingsReminder.
  ///
  /// In en, this message translates to:
  /// **'Daily reminder'**
  String get settingsReminder;

  /// No description provided for @settingsReminderTime.
  ///
  /// In en, this message translates to:
  /// **'Reminder time'**
  String get settingsReminderTime;

  /// No description provided for @settingsReminderBlocked.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off for Kiyo'**
  String get settingsReminderBlocked;

  /// No description provided for @homeLetterSet.
  ///
  /// In en, this message translates to:
  /// **'Letters {number}'**
  String homeLetterSet(int number);

  /// No description provided for @homeLetters.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 letter} other{{count} letters}}'**
  String homeLetters(int count);

  /// No description provided for @lettersLearned.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 letter learned} other{{count} letters learned}}'**
  String lettersLearned(int count);

  /// No description provided for @practicePickLetter.
  ///
  /// In en, this message translates to:
  /// **'What sound does this letter make?'**
  String get practicePickLetter;

  /// No description provided for @practiceReadSign.
  ///
  /// In en, this message translates to:
  /// **'What does the sign say?'**
  String get practiceReadSign;

  /// No description provided for @signBus.
  ///
  /// In en, this message translates to:
  /// **'Bus board'**
  String get signBus;

  /// No description provided for @signStreet.
  ///
  /// In en, this message translates to:
  /// **'Street name board'**
  String get signStreet;

  /// No description provided for @signShop.
  ///
  /// In en, this message translates to:
  /// **'Shop sign'**
  String get signShop;

  /// No description provided for @signOffice.
  ///
  /// In en, this message translates to:
  /// **'Office board'**
  String get signOffice;

  /// No description provided for @signNotice.
  ///
  /// In en, this message translates to:
  /// **'Notice'**
  String get signNotice;

  /// No description provided for @signRoute.
  ///
  /// In en, this message translates to:
  /// **'Route {route}'**
  String signRoute(String route);

  /// No description provided for @practiceSay.
  ///
  /// In en, this message translates to:
  /// **'Say this'**
  String get practiceSay;

  /// No description provided for @practiceSayTap.
  ///
  /// In en, this message translates to:
  /// **'Tap to speak'**
  String get practiceSayTap;

  /// No description provided for @practiceSayStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get practiceSayStop;

  /// No description provided for @practiceSayListening.
  ///
  /// In en, this message translates to:
  /// **'Listening...'**
  String get practiceSayListening;

  /// No description provided for @practiceSayAgain.
  ///
  /// In en, this message translates to:
  /// **'Not quite. Try again.'**
  String get practiceSayAgain;

  /// No description provided for @practiceSayNothing.
  ///
  /// In en, this message translates to:
  /// **'Didn\'t catch that. Try again.'**
  String get practiceSayNothing;

  /// No description provided for @practiceSayGoogle.
  ///
  /// In en, this message translates to:
  /// **'Your voice goes to Google to be checked.'**
  String get practiceSayGoogle;

  /// No description provided for @practiceSaySkip.
  ///
  /// In en, this message translates to:
  /// **'Can\'t speak now'**
  String get practiceSaySkip;

  /// No description provided for @practiceSayMissed.
  ///
  /// In en, this message translates to:
  /// **'Keep practising'**
  String get practiceSayMissed;

  /// No description provided for @practiceSayOffline.
  ///
  /// In en, this message translates to:
  /// **'No connection, so no speaking this time'**
  String get practiceSayOffline;

  /// No description provided for @practiceSayOff.
  ///
  /// In en, this message translates to:
  /// **'Speaking practice is off. Settings can turn it back on.'**
  String get practiceSayOff;

  /// No description provided for @practiceSayUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Can\'t check your speaking now, so no speaking this time'**
  String get practiceSayUnavailable;

  /// No description provided for @practiceSayHeard.
  ///
  /// In en, this message translates to:
  /// **'Heard: {words}'**
  String practiceSayHeard(String words);

  /// No description provided for @settingsSpeaking.
  ///
  /// In en, this message translates to:
  /// **'Speaking practice'**
  String get settingsSpeaking;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en', 'ta'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ta':
      return AppLocalizationsTa();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
