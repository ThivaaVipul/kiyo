import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:kiyo/core/settings/settings_store.dart';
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

/// Shown only after a check the learner asked for.
class UpdateLatest extends UpdateState {
  const UpdateLatest();
}

/// Shown only after a check the learner asked for.
class UpdateFailed extends UpdateState {
  const UpdateFailed();
}

/// Looks for a newer release once a day, quietly, or when asked from Settings.
class UpdateCubit extends Cubit<UpdateState> {
  UpdateCubit({
    required this._source,
    required this._store,
    required this._installed,
    required this._enabled,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now,
       super(const UpdateIdle());

  final UpdateSource _source;
  final SettingsStore _store;
  final int _installed;
  final bool _enabled;
  final DateTime Function() _now;

  // A little under a day, so a phone opened at the same time each morning still checks.
  static const checkEvery = Duration(hours: 20);

  bool get enabled => _enabled;

  Future<void> checkDaily() async {
    if (!_enabled) return;
    final last = _store.lastUpdateCheck;
    if (last != null && _now().difference(last) < checkEvery) return;
    await _check(asked: false);
  }

  Future<void> checkNow() async {
    if (_enabled) await _check(asked: true);
  }

  void dismiss() => emit(const UpdateIdle());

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
