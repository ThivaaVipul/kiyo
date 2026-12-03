import 'dart:async';
import 'dart:io';

import 'package:kiyo/core/feedback/feedback.dart';
import 'package:kiyo/core/settings/settings_store.dart';
import 'package:kiyo/core/update/apk_downloads.dart';
import 'package:kiyo/core/update/apk_installer.dart';
import 'package:kiyo/core/update/updates.dart';

class FakeSettingsStore implements SettingsStore {
  FakeSettingsStore({
    this.language,
    this.lastUpdateCheck,
    this.sound = true,
    this.vibration = true,
    this.reminder,
    this.dailyGoal = 1,
    this.welcomed = true,
    this.speaking = true,
  });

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

  @override
  int? reminder;

  @override
  Future<void> setReminder(int? minutes) async => reminder = minutes;

  @override
  int dailyGoal;

  @override
  Future<void> setDailyGoal(int sessions) async => dailyGoal = sessions;

  @override
  bool welcomed;

  @override
  Future<void> setWelcomed(bool done) async => welcomed = done;

  @override
  bool speaking;

  @override
  Future<void> setSpeaking(bool on) async => speaking = on;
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

/// The checksum both fakes agree on, so a download checks out unless a test says otherwise.
const fakeSum = 'f00d';

class FakeUpdateSource implements UpdateSource {
  FakeUpdateSource({this.release, this.error});

  Release? release;
  Exception? error;
  int calls = 0;

  /// What the release's checksums give its APK; [sumError] makes reading them fail.
  String sum = fakeSum;
  Exception? sumError;

  @override
  Future<Release?> latest() async {
    calls++;
    if (error case final error?) throw error;
    return release;
  }

  @override
  Future<String> sha256Of(Release release) async {
    if (sumError case final error?) throw error;
    return sum;
  }
}

/// Downloads that report [steps] of [total] bytes, then wait on [hold] if a test holds them, then fail with [error]
/// or hand back a file that is never written.
class FakeApkDownloads implements ApkDownloads {
  List<int> steps = const [50, 100];
  int total = 100;
  Completer<void>? hold;
  Exception? error;
  String sum = fakeSum;

  /// Holds the checksum until completed, to stop a download while its APK is checked.
  Completer<void>? hashing;

  final downloads = <Release>[];
  final deleted = <String>[];
  final cleanedUpTo = <int>[];

  @override
  Future<File> download(Release release, {required DownloadProgress onProgress, required Future<void> cancel}) async {
    downloads.add(release);
    for (final received in steps) {
      onProgress(received, total);
    }
    if (hold case final hold?) {
      // Like the real download, stopping it ends it with an error.
      await Future.any([hold.future, cancel.then<void>((_) => throw const HttpException('stopped'))]);
    }
    if (error case final error?) throw error;
    return File('updates/${release.apkName}');
  }

  @override
  Future<String> sha256Of(File apk) async {
    await hashing?.future;
    return sum;
  }

  @override
  Future<void> delete(File apk) async => deleted.add(apk.path);

  @override
  Future<void> cleanUp(int installed) async => cleanedUpTo.add(installed);
}

class FakeApkInstaller implements ApkInstaller {
  Exception? error;
  final opened = <String>[];

  @override
  Future<void> install(File apk) async {
    opened.add(apk.path);
    if (error case final error?) throw error;
  }
}

Release releaseOf(String version) => Release(
  build: buildOf(version)!,
  apkName: 'kiyo-$version-arm64.apk',
  apk: Uri.parse('https://example.com/kiyo-$version-arm64.apk'),
  sums: Uri.parse('https://example.com/$version/SHA256SUMS.txt'),
  size: 23928620,
);
