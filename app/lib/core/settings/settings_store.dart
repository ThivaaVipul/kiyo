import 'package:shared_preferences/shared_preferences.dart';

/// The few settings kept on the phone (progress gets its own database in M4).
abstract interface class SettingsStore {
  /// `ta` or `en`; null until the learner picks one.
  String? get language;

  Future<void> setLanguage(String code);

  DateTime? get lastUpdateCheck;

  Future<void> setLastUpdateCheck(DateTime time);

  /// The feedback sounds; on until the learner turns them off.
  bool get sound;

  Future<void> setSound(bool on);

  /// The light buzz that goes with them; on until the learner turns it off.
  bool get vibration;

  Future<void> setVibration(bool on);
}

class PrefsSettingsStore implements SettingsStore {
  PrefsSettingsStore._(this._prefs);

  static const _language = 'language';
  static const _lastUpdateCheck = 'last_update_check';
  static const _sound = 'sound';
  static const _vibration = 'vibration';

  final SharedPreferencesWithCache _prefs;

  static Future<PrefsSettingsStore> open() async => PrefsSettingsStore._(
    await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(
        allowList: {_language, _lastUpdateCheck, _sound, _vibration},
      ),
    ),
  );

  @override
  String? get language => _prefs.getString(_language);

  @override
  Future<void> setLanguage(String code) => _prefs.setString(_language, code);

  @override
  DateTime? get lastUpdateCheck {
    final millis = _prefs.getInt(_lastUpdateCheck);
    return millis == null ? null : DateTime.fromMillisecondsSinceEpoch(millis);
  }

  @override
  Future<void> setLastUpdateCheck(DateTime time) => _prefs.setInt(_lastUpdateCheck, time.millisecondsSinceEpoch);

  @override
  bool get sound => _prefs.getBool(_sound) ?? true;

  @override
  Future<void> setSound(bool on) => _prefs.setBool(_sound, on);

  @override
  bool get vibration => _prefs.getBool(_vibration) ?? true;

  @override
  Future<void> setVibration(bool on) => _prefs.setBool(_vibration, on);
}
