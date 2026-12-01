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
  String get m4HomeSlot => '';
}
