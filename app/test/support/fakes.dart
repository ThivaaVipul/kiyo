import 'package:kiyo/core/settings/settings_store.dart';
import 'package:kiyo/core/update/updates.dart';

class FakeSettingsStore implements SettingsStore {
  FakeSettingsStore({this.language, this.lastUpdateCheck});

  @override
  String? language;

  @override
  DateTime? lastUpdateCheck;

  @override
  Future<void> setLanguage(String code) async => language = code;

  @override
  Future<void> setLastUpdateCheck(DateTime time) async => lastUpdateCheck = time;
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
