import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:kiyo/core/settings/settings_store.dart';
import 'package:kiyo/core/update/apk_downloads.dart';
import 'package:kiyo/core/update/apk_installer.dart';
import 'package:kiyo/core/update/updates.dart';

sealed class UpdateState extends Equatable {
  const UpdateState();

  @override
  List<Object?> get props => [];
}

/// Nothing to show.
class UpdateIdle extends UpdateState {
  const UpdateIdle();
}

class UpdateChecking extends UpdateState {
  const UpdateChecking();
}

/// A newer version is out.
class UpdateReady extends UpdateState {
  const UpdateReady(this.release);

  final Release release;

  @override
  List<Object?> get props => [release];
}

/// The learner tapped Update and the APK is on its way.
class UpdateDownloading extends UpdateState {
  const UpdateDownloading(this.release, {this.percent = 0});

  final Release release;

  /// From 0 to 100; null while the size is unknown.
  final int? percent;

  @override
  List<Object?> get props => [release, percent];
}

/// The APK matched the release's checksums: Android's installer opens on it, at once or when the learner leaves the
/// lesson or review under way. Still here when the learner comes back without installing, to install it again.
class UpdateDownloaded extends UpdateState {
  const UpdateDownloaded(this.release, this.apk);

  final Release release;
  final File apk;

  @override
  List<Object?> get props => [release, apk.path];
}

/// The download broke off, didn't match its checksum, or the installer wouldn't open; its file is gone.
class UpdateDownloadFailed extends UpdateState {
  const UpdateDownloadFailed(this.release);

  final Release release;

  @override
  List<Object?> get props => [release];
}

/// Shown only after a check the learner asked for.
class UpdateLatest extends UpdateState {
  const UpdateLatest();
}

/// Shown only after a check the learner asked for.
class UpdateFailed extends UpdateState {
  const UpdateFailed();
}

/// Looks for a newer release once a day, quietly, or when asked from Settings. Update downloads it into the app's
/// cache while the learner carries on, checks it against the release's checksums and opens Android's installer,
/// never during a lesson or review.
class UpdateCubit extends Cubit<UpdateState> {
  UpdateCubit({
    required this._source,
    required this._downloads,
    required this._installer,
    required this._store,
    required this._installed,
    required this._enabled,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now,
       super(const UpdateIdle());

  final UpdateSource _source;
  final ApkDownloads _downloads;
  final ApkInstaller _installer;
  final SettingsStore _store;
  final int _installed;
  final bool _enabled;
  final DateTime Function() _now;

  /// Completing it stops the download under way.
  Completer<void>? _stop;

  /// A lesson or review is on screen. The installer restarts Kiyo on Update, which would lose the session.
  bool _inSession = false;

  /// A checked APK waits for the session to end before the installer opens.
  bool _installWhenFree = false;

  // A little under a day, so a phone opened at the same time each morning still checks.
  static const checkEvery = Duration(hours: 20);

  bool get enabled => _enabled;

  /// At app start: removes the downloads this build has caught up with, then the daily check.
  Future<void> start() async {
    if (!_enabled) return;
    try {
      await _downloads.cleanUp(_installed);
    } on Exception {
      // A file left behind only takes space; the next start tries again.
    }
    await checkDaily();
  }

  Future<void> checkDaily() async {
    if (!_enabled) return;
    final last = _store.lastUpdateCheck;
    if (last != null && _now().difference(last) < checkEvery) return;
    await _check(asked: false);
  }

  Future<void> checkNow() async {
    if (!_enabled || state is UpdateChecking || state is UpdateDownloading) return;
    await _check(asked: true);
  }

  void dismiss() {
    if (state is UpdateDownloading) return;
    _installWhenFree = false;
    emit(const UpdateIdle());
  }

  /// Says whether a lesson or review is on screen. Leaving one opens the installer on an APK checked meanwhile.
  void sessionChanged({required bool inSession}) {
    _inSession = inSession;
    if (inSession || !_installWhenFree) return;
    _installWhenFree = false;
    unawaited(install());
  }

  /// Downloads the release on offer, checks it against the release's checksums, then opens the installer.
  Future<void> download() async {
    final release = switch (state) {
      UpdateReady(:final release) || UpdateDownloadFailed(:final release) => release,
      _ => null,
    };
    if (!_enabled || release == null) return;
    final stop = _stop = Completer<void>();
    emit(UpdateDownloading(release));
    File? apk;
    try {
      final expected = await _source.sha256Of(release);
      if (stop.isCompleted) return;
      apk = await _downloads.download(
        release,
        cancel: stop.future,
        onProgress: (received, total) {
          if (stop.isCompleted) return;
          // Equal states are dropped, so the banner redraws once a percent at most.
          emit(UpdateDownloading(release, percent: total > 0 ? math.min(100, received * 100 ~/ total) : null));
        },
      );
      if (await _downloads.sha256Of(apk) != expected) throw const FormatException('The APK does not match');
      if (stop.isCompleted) return;
      final checked = apk;
      apk = null;
      emit(UpdateDownloaded(release, checked));
      if (_inSession) {
        _installWhenFree = true;
      } else {
        await install();
      }
    } on Exception {
      if (!stop.isCompleted) emit(UpdateDownloadFailed(release));
    } finally {
      // A download that was stopped or failed its check.
      if (apk != null) await _discard(apk);
      if (identical(_stop, stop)) _stop = null;
    }
  }

  /// Stops the download; the release stays on offer.
  void cancel() {
    if (state case UpdateDownloading(:final release)) {
      _stopDownload();
      emit(UpdateReady(release));
    }
  }

  /// Opens Android's installer for the checked APK, again if the learner came back without installing.
  Future<void> install() async {
    if (state case UpdateDownloaded(:final release, :final apk)) {
      try {
        await _installer.install(apk);
      } on Exception {
        await _discard(apk);
        if (!isClosed) emit(UpdateDownloadFailed(release));
      }
    }
  }

  @override
  Future<void> close() {
    _stopDownload();
    return super.close();
  }

  void _stopDownload() {
    final stop = _stop;
    if (stop != null && !stop.isCompleted) stop.complete();
  }

  Future<void> _discard(File apk) async {
    try {
      await _downloads.delete(apk);
    } on Exception {
      // Whatever is left is checked again before it is ever installed.
    }
  }

  Future<void> _check({required bool asked}) async {
    emit(const UpdateChecking());
    try {
      final release = await _source.latest();
      await _store.setLastUpdateCheck(_now());
      if (release != null && release.build > _installed) {
        emit(UpdateReady(release));
      } else {
        emit(asked ? const UpdateLatest() : const UpdateIdle());
      }
    } on Exception {
      emit(asked ? const UpdateFailed() : const UpdateIdle());
    }
  }
}
