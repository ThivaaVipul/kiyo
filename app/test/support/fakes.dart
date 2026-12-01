import 'package:kiyo/core/feedback/feedback.dart';
import 'package:kiyo/core/settings/settings_store.dart';
import 'package:kiyo/core/update/updates.dart';

class FakeSettingsStore implements SettingsStore {
  FakeSettingsStore({this.language, this.lastUpdateCheck, this.sound = true, this.vibration = true});

  @override
  String? language;

  @override
  DateTime? lastUpdateCheck;

  @override
  bool sound;

  @override
  bool vibration;

  @override
  Future<void> setLanguage(String code) async => language = code;

  @override
  Future<void> setLastUpdateCheck(DateTime time) async => lastUpdateCheck = time;

  @override
  Future<void> setSound(bool on) async => sound = on;

  @override
  Future<void> setVibration(bool on) async => vibration = on;
}

class FakeSound implements SoundPlayer {
  FakeSound({this.fails = false});

  /// Throws on load, like a missing asset.
  final bool fails;
  String? asset;
  int plays = 0;
  bool disposed = false;

  @override
  Future<void> load(String asset) async {
    if (fails) throw Exception('no sound at $asset');
    this.asset = asset;
  }

  @override
  Future<void> play() async => plays++;

  @override
  Future<void> dispose() async => disposed = true;
}

class FakeUpdateSource implements UpdateSource {
  FakeUpdateSource({this.release, this.error});

  Release? release;
  Exception? error;
  int calls = 0;

  @override
  Future<Release?> latest() async {
    calls++;
    if (error case final error?) throw error;
    return release;
  }
}

Release releaseOf(String version) =>
    Release(build: buildOf(version)!, apk: Uri.parse('https://example.com/kiyo-$version-arm64.apk'));
