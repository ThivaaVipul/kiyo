import 'package:shared_preferences/shared_preferences.dart';

/// The few settings kept on the phone (progress gets its own database in M4).
abstract interface class SettingsStore {
  /// `ta` or `en`; null until the learner picks one.
  String? get language;

  Future<void> setLanguage(String code);

  DateTime? get lastUpdateCheck;

  Future<void> setLastUpdateCheck(DateTime time);
}

class PrefsSettingsStore implements SettingsStore {
  PrefsSettingsStore._(this._prefs);

  static const _language = 'language';
  static const _lastUpdateCheck = 'last_update_check';

  final SharedPreferencesWithCache _prefs;

  static Future<PrefsSettingsStore> open() async => PrefsSettingsStore._(
    await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(allowList: {_language, _lastUpdateCheck}),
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
}
