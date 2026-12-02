import 'dart:async';
import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/features/update/cubit/update_cubit.dart';

import '../../support/fakes.dart';

void main() {
  final now = DateTime(2026, 12, 1, 8);
  final release = releaseOf('0.2.0');
  final apk = File('updates/kiyo-0.2.0-arm64.apk');
  late FakeSettingsStore store;
  late FakeUpdateSource source;
  late FakeApkDownloads downloads;
  late FakeApkInstaller installer;

  setUp(() {
    store = FakeSettingsStore();
    source = FakeUpdateSource(release: release);
    downloads = FakeApkDownloads();
    installer = FakeApkInstaller();
  });

  UpdateCubit cubit({bool enabled = true, int installed = 1000}) => UpdateCubit(
    source: source,
    downloads: downloads,
    installer: installer,
    store: store,
    installed: installed,
    enabled: enabled,
    now: () => now,
  );

  /// Offering [release], as after the daily check.
  UpdateState offering() => UpdateReady(release);

  group('checking', () {
    blocTest<UpdateCubit, UpdateState>(
      'a build that does not update (local or Play) never asks, downloads or cleans up',
      build: () => cubit(enabled: false),
      act: (c) async {
        await c.start();
        await c.checkNow();
        await c.download();
      },
      expect: () => <UpdateState>[],
      verify: (_) {
        expect(source.calls, 0);
        expect(downloads.cleanedUpTo, isEmpty);
        expect(downloads.downloads, isEmpty);
        expect(installer.opened, isEmpty);
      },
    );

    blocTest<UpdateCubit, UpdateState>(
      'start removes the downloads this build has caught up with, then checks',
      build: cubit,
      act: (c) => c.start(),
      expect: () => [const UpdateChecking(), UpdateReady(release)],
      verify: (_) => expect(downloads.cleanedUpTo, [1000]),
    );

    blocTest<UpdateCubit, UpdateState>(
      'shows a newer release',
      build: cubit,
      act: (c) => c.checkDaily(),
      expect: () => [const UpdateChecking(), UpdateReady(release)],
      verify: (_) => expect(store.lastUpdateCheck, now),
    );

    blocTest<UpdateCubit, UpdateState>(
      'asks at most once in 20 hours',
      setUp: () => store.lastUpdateCheck = now.subtract(const Duration(hours: 19)),
      build: cubit,
      act: (c) => c.checkDaily(),
      expect: () => <UpdateState>[],
      verify: (_) => expect(source.calls, 0),
    );

    blocTest<UpdateCubit, UpdateState>(
      'stays quiet when up to date, unless asked',
      setUp: () => source.release = releaseOf('0.1.0'),
      build: cubit,
      act: (c) async {
        await c.checkDaily();
        await c.checkNow();
      },
      expect: () => const [UpdateChecking(), UpdateIdle(), UpdateChecking(), UpdateLatest()],
    );

    blocTest<UpdateCubit, UpdateState>(
      'a failed check is shown only when asked',
      setUp: () => source.error = const HttpException('offline'),
      build: cubit,
      act: (c) async {
        await c.checkDaily();
        await c.checkNow();
      },
      expect: () => const [UpdateChecking(), UpdateIdle(), UpdateChecking(), UpdateFailed()],
    );

    blocTest<UpdateCubit, UpdateState>(
      'not now hides the card',
      build: cubit,
      act: (c) async {
        await c.checkDaily();
        c.dismiss();
      },
      skip: 2,
      expect: () => const [UpdateIdle()],
    );
  });

  group('Update', () {
    blocTest<UpdateCubit, UpdateState>(
      'downloads with progress, checks the APK against the sums, then opens the installer',
      setUp: () => downloads.steps = [10, 25, 26, 100],
      build: cubit,
      act: (c) async {
        await c.checkNow();
        await c.download();
      },
      expect: () => [
        const UpdateChecking(),
        UpdateReady(release),
        UpdateDownloading(release),
        UpdateDownloading(release, percent: 10),
        UpdateDownloading(release, percent: 25),
        UpdateDownloading(release, percent: 26),
        UpdateDownloading(release, percent: 100),
        UpdateDownloaded(release, apk),
      ],
      verify: (_) {
        expect(downloads.downloads, [release]);
        expect(installer.opened, [apk.path]);
        expect(downloads.deleted, isEmpty);
      },
    );

    blocTest<UpdateCubit, UpdateState>(
      'progress redraws once a percent at most',
      setUp: () => downloads
        ..total = 1000
        ..steps = [1, 9, 10, 11, 19, 20],
      build: cubit,
      seed: offering,
      act: (c) => c.download(),
      expect: () => [
        UpdateDownloading(release),
        UpdateDownloading(release, percent: 1),
        UpdateDownloading(release, percent: 2),
        UpdateDownloaded(release, apk),
      ],
    );

    blocTest<UpdateCubit, UpdateState>(
      'a download of unknown size shows a moving bar',
      setUp: () => downloads
        ..total = 0
        ..steps = [5],
      build: cubit,
      seed: offering,
      act: (c) => c.download(),
      expect: () => [
        UpdateDownloading(release),
        UpdateDownloading(release, percent: null),
        UpdateDownloaded(release, apk),
      ],
    );

    blocTest<UpdateCubit, UpdateState>(
      'Cancel stops the download and offers the release again',
      setUp: () => downloads.hold = Completer<void>(),
      build: cubit,
      seed: offering,
      act: (c) async {
        final download = c.download();
        await pumpEventQueue();
        c.cancel();
        await download;
      },
      expect: () => [
        UpdateDownloading(release),
        UpdateDownloading(release, percent: 50),
        UpdateDownloading(release, percent: 100),
        UpdateReady(release),
      ],
      verify: (_) => expect(installer.opened, isEmpty),
    );

    blocTest<UpdateCubit, UpdateState>(
      'Cancel while the APK is being checked deletes it',
      setUp: () => downloads.hashing = Completer<void>(),
      build: cubit,
      seed: offering,
      act: (c) async {
        final download = c.download();
        await pumpEventQueue();
        c.cancel();
        downloads.hashing!.complete();
        await download;
      },
      skip: 3,
      expect: () => [UpdateReady(release)],
      verify: (_) {
        expect(downloads.deleted, [apk.path]);
        expect(installer.opened, isEmpty);
      },
    );

    blocTest<UpdateCubit, UpdateState>(
      'an APK that does not match the sums fails and is deleted',
      setUp: () => downloads.sum = 'bad0',
      build: cubit,
      seed: offering,
      act: (c) => c.download(),
      skip: 3,
      expect: () => [UpdateDownloadFailed(release)],
      verify: (_) {
        expect(downloads.deleted, [apk.path]);
        expect(installer.opened, isEmpty);
      },
    );

    blocTest<UpdateCubit, UpdateState>(
      'sums that cannot be read fail before anything is downloaded',
      setUp: () => source.sumError = const SocketException('offline'),
      build: cubit,
      seed: offering,
      act: (c) => c.download(),
      expect: () => [UpdateDownloading(release), UpdateDownloadFailed(release)],
      verify: (_) => expect(downloads.downloads, isEmpty),
    );

    blocTest<UpdateCubit, UpdateState>(
      'a broken download fails, and Try again downloads it again',
      setUp: () => downloads.error = const SocketException('connection reset'),
      build: cubit,
      seed: offering,
      act: (c) async {
        await c.download();
        downloads.error = null;
        await c.download();
      },
      skip: 3,
      expect: () => [
        UpdateDownloadFailed(release),
        UpdateDownloading(release),
        UpdateDownloading(release, percent: 50),
        UpdateDownloading(release, percent: 100),
        UpdateDownloaded(release, apk),
      ],
      verify: (_) {
        expect(downloads.downloads, [release, release]);
        expect(installer.opened, [apk.path]);
      },
    );

    blocTest<UpdateCubit, UpdateState>(
      'Install again opens the installer on the same file, without downloading again',
      build: cubit,
      seed: offering,
      act: (c) async {
        await c.download();
        await c.install();
      },
      skip: 4,
      expect: () => <UpdateState>[],
      verify: (c) {
        expect(c.state, UpdateDownloaded(release, apk));
        expect(downloads.downloads, [release]);
        expect(installer.opened, [apk.path, apk.path]);
      },
    );

    blocTest<UpdateCubit, UpdateState>(
      'an installer that will not open fails and deletes the file',
      setUp: () => installer.error = PlatformException(code: 'install'),
      build: cubit,
      seed: offering,
      act: (c) => c.download(),
      skip: 3,
      expect: () => [UpdateDownloaded(release, apk), UpdateDownloadFailed(release)],
      verify: (_) => expect(downloads.deleted, [apk.path]),
    );

    blocTest<UpdateCubit, UpdateState>(
      'Check for updates waits while a download is under way',
      setUp: () => downloads.hold = Completer<void>(),
      build: cubit,
      seed: offering,
      act: (c) async {
        unawaited(c.download());
        await pumpEventQueue();
        await c.checkNow();
        c.dismiss();
      },
      expect: () => [
        UpdateDownloading(release),
        UpdateDownloading(release, percent: 50),
        UpdateDownloading(release, percent: 100),
      ],
      verify: (_) => expect(source.calls, 0),
    );

    test('closing the app stops the download', () async {
      downloads.hold = Completer<void>();
      final c = cubit();
      await c.checkNow();
      final download = c.download();
      await pumpEventQueue();
      await c.close();
      await download;
      expect(installer.opened, isEmpty);
    });
  });

  group('the installer restarts Kiyo, so never in a lesson or review', () {
    blocTest<UpdateCubit, UpdateState>(
      'an APK checked during a session waits for it to end',
      build: cubit,
      seed: offering,
      act: (c) async {
        c.sessionChanged(inSession: true);
        await c.download();
      },
      skip: 3,
      expect: () => [UpdateDownloaded(release, apk)],
      verify: (_) => expect(installer.opened, isEmpty),
    );

    blocTest<UpdateCubit, UpdateState>(
      'leaving the session opens the installer, once',
      build: cubit,
      seed: offering,
      act: (c) async {
        c.sessionChanged(inSession: true);
        await c.download();
        c.sessionChanged(inSession: false);
        await pumpEventQueue();
        // Back from the installer without installing, then through another lesson.
        c
          ..sessionChanged(inSession: true)
          ..sessionChanged(inSession: false);
        await pumpEventQueue();
      },
      verify: (c) {
        expect(installer.opened, [apk.path]);
        expect(c.state, UpdateDownloaded(release, apk));
      },
    );

    blocTest<UpdateCubit, UpdateState>(
      'an APK checked on Home or Settings opens the installer at once',
      build: cubit,
      seed: offering,
      act: (c) async {
        c
          ..sessionChanged(inSession: true)
          ..sessionChanged(inSession: false);
        await c.download();
      },
      verify: (_) => expect(installer.opened, [apk.path]),
    );

    blocTest<UpdateCubit, UpdateState>(
      'Not now drops an install that was waiting',
      build: cubit,
      seed: offering,
      act: (c) async {
        c.sessionChanged(inSession: true);
        await c.download();
        c
          ..dismiss()
          ..sessionChanged(inSession: false);
        await pumpEventQueue();
      },
      verify: (_) => expect(installer.opened, isEmpty),
    );
  });
}
