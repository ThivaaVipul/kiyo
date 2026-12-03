import 'dart:async';

import 'package:flutter/material.dart';

import 'package:kiyo/app/app.dart';
import 'package:kiyo/core/audio/just_audio_clip_player.dart';
import 'package:kiyo/core/content/content.dart';
import 'package:kiyo/core/feedback/feedback.dart';
import 'package:kiyo/core/progress/drift_progress_store.dart';
import 'package:kiyo/core/reminder/local_reminder.dart';
import 'package:kiyo/core/settings/settings_store.dart';
import 'package:kiyo/core/speech/device_speech_check.dart';
import 'package:kiyo/core/update/apk_downloads.dart';
import 'package:kiyo/core/update/apk_installer.dart';
import 'package:kiyo/core/update/updates.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await PrefsSettingsStore.open();
  final feedback = FeedbackPlayer(settings: store);
  // Loaded while Home draws, so the first right answer sounds without a delay.
  unawaited(feedback.preload());
  runApp(
    KiyoApp(
      store: store,
      updates: GitHubReleases(),
      downloads: CacheApkDownloads(),
      installer: const AndroidApkInstaller(),
      content: AssetContentRepository(),
      progress: DriftProgressStore.open(),
      clips: JustAudioClipPlayer(),
      feedback: feedback,
      reminder: LocalReminder(),
      speech: DeviceSpeechCheck(settings: store),
      updatesOn: updatesEnabled,
    ),
  );
}
