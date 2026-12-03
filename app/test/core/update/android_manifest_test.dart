import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// The Dart tests fake the installer, so these pin down the Android side it relies on: without the provider's
// meta-data, FileProvider.getUriForFile throws on the phone and every in-app update ends in Retry.
void main() {
  final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
  final provider = RegExp(r'<provider\b(.*?)</provider>', dotAll: true)
      .allMatches(manifest)
      .map((m) => m.group(0)!)
      .firstWhere((block) => block.contains('android:name=".UpdateFileProvider"'), orElse: () => '');

  test('Speak and check may use the microphone and see the speech recognizer', () {
    expect(manifest, contains('<uses-permission android:name="android.permission.RECORD_AUDIO" />'));
    final queries = RegExp(r'<queries>(.*?)</queries>', dotAll: true).firstMatch(manifest)?.group(1) ?? '';
    expect(queries, contains('<action android:name="android.speech.RecognitionService"/>'));
  });

  test('the app may hand an APK to the installer', () {
    expect(manifest, contains('<uses-permission android:name="android.permission.REQUEST_INSTALL_PACKAGES" />'));
  });

  test('the update provider is private, grants reads and names its folders in meta-data', () {
    expect(provider, isNotEmpty, reason: 'no <provider> for .UpdateFileProvider with a body');
    expect(provider, contains(r'android:authorities="${applicationId}.updates"'));
    expect(provider, contains('android:exported="false"'));
    expect(provider, contains('android:grantUriPermissions="true"'));
    expect(
      provider,
      matches(
        RegExp(
          r'<meta-data\s+android:name="android\.support\.FILE_PROVIDER_PATHS"\s+android:resource="@xml/update_paths"\s*/>',
        ),
      ),
    );
  });

  test('the shared folder is the cache folder the downloads go to', () {
    final paths = File('android/app/src/main/res/xml/update_paths.xml').readAsStringSync();
    expect(paths, contains('<cache-path name="updates" path="updates/" />'));
    final activity = File('android/app/src/main/kotlin/app/kiyo/MainActivity.kt').readAsStringSync();
    expect(activity, contains(r'"$packageName.updates"'));
  });
}
