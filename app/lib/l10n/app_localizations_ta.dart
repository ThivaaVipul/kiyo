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
  String get m4HomeSlot => '';
}
