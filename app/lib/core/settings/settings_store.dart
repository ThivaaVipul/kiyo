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

  /// The daily reminder, in minutes after midnight; null when it is off.
  int? get reminder;

  Future<void> setReminder(int? minutes);

  /// Sessions a day that fill the daily goal ring.
  int get dailyGoal;

  Future<void> setDailyGoal(int sessions);

  /// True once the first-open welcome is done.
  bool get welcomed;

  Future<void> setWelcomed(bool done);

  /// Speak and check in lessons; on until the learner turns it off, or refuses the microphone.
  bool get speaking;

  Future<void> setSpeaking(bool on);
}

class PrefsSettingsStore implements SettingsStore {
  PrefsSettingsStore._(this._prefs);

  static const _language = 'language';
  static const _lastUpdateCheck = 'last_update_check';
  static const _sound = 'sound';
  static const _vibration = 'vibration';
  static const _reminder = 'reminder';
  static const _dailyGoal = 'daily_goal';
  static const _welcomed = 'welcomed';
  static const _speaking = 'speaking';

  final SharedPreferencesWithCache _prefs;

  static Future<PrefsSettingsStore> open() async => PrefsSettingsStore._(
    await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(
        allowList: {_language, _lastUpdateCheck, _sound, _vibration, _reminder, _dailyGoal, _welcomed, _speaking},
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

  @override
  int? get reminder => _prefs.getInt(_reminder);

  @override
  Future<void> setReminder(int? minutes) =>
      minutes == null ? _prefs.remove(_reminder) : _prefs.setInt(_reminder, minutes);

  @override
  int get dailyGoal => _prefs.getInt(_dailyGoal) ?? 1;

  @override
  Future<void> setDailyGoal(int sessions) => _prefs.setInt(_dailyGoal, sessions);

  @override
  bool get welcomed => _prefs.getBool(_welcomed) ?? false;

  @override
  Future<void> setWelcomed(bool done) => _prefs.setBool(_welcomed, done);

  @override
  bool get speaking => _prefs.getBool(_speaking) ?? true;

  @override
  Future<void> setSpeaking(bool on) => _prefs.setBool(_speaking, on);
}
