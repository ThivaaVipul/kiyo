import 'dart:io';

import 'package:flutter/services.dart';

/// Hands a downloaded APK to Android's package installer, where the learner confirms the update.
abstract interface class ApkInstaller {
  /// Opens the installer for [apk]; throws when it can't be opened.
  Future<void> install(File apk);
}

/// MainActivity's channel, which opens the installer on a content URI from its FileProvider. The first time, Android
/// itself asks the learner to allow installs from Kiyo, then carries on.
class AndroidApkInstaller implements ApkInstaller {
  const AndroidApkInstaller();

  static const channel = MethodChannel('app.kiyo/updates');

  @override
  Future<void> install(File apk) => channel.invokeMethod<void>('install', {'path': apk.path});
}
