import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/core/update/apk_installer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(() => messenger.setMockMethodCallHandler(AndroidApkInstaller.channel, null));

  test("asks MainActivity to open the installer on the APK's path", () async {
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(AndroidApkInstaller.channel, (call) async {
      calls.add(call);
      return null;
    });
    await const AndroidApkInstaller().install(File('/cache/updates/kiyo-0.4.1-arm64.apk'));
    expect(calls.single.method, 'install');
    expect(calls.single.arguments, {'path': '/cache/updates/kiyo-0.4.1-arm64.apk'});
  });

  test('throws when the installer cannot be opened', () {
    messenger.setMockMethodCallHandler(
      AndroidApkInstaller.channel,
      (call) async => throw PlatformException(code: 'install', message: 'No installer'),
    );
    expect(const AndroidApkInstaller().install(File('kiyo.apk')), throwsA(isA<PlatformException>()));
  });
}
