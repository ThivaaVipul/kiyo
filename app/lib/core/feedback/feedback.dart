import 'dart:async';

import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';

import 'package:kiyo/core/settings/settings_store.dart';

/// The moments that get a short sound and a light buzz (sounds: assets/sfx/README.md).
enum Cue {
  /// A tile placed or a card turned.
  tap('assets/sfx/tap.ogg', [HapticFeedback.selectionClick]),
  right('assets/sfx/right.ogg', [HapticFeedback.lightImpact]),

  /// Two light taps, in step with the sound's two falling notes.
  wrong('assets/sfx/wrong.ogg', [HapticFeedback.lightImpact, HapticFeedback.lightImpact]),

  /// A lesson finished.
  done('assets/sfx/done.ogg', [HapticFeedback.mediumImpact]);

  const Cue(this.asset, this.buzz);

  final String asset;

  /// The haptics, played [FeedbackPlayer.buzzGap] apart. Only the light kinds that every Android
  /// version from 8 on supports (the success and error kinds need Android 11).
  final List<Future<void> Function()> buzz;
}

/// One preloaded sound: just_audio on the phone, a fake in tests.
abstract interface class SoundPlayer {
  Future<void> load(String asset);

  /// Plays from the start, cutting off the last play if it still sounds.
  Future<void> play();

  Future<void> dispose();
}

class JustAudioSound implements SoundPlayer {
  // Never takes audio focus, so a cue plays over the learner's music instead of pausing it.
  final _player = AudioPlayer(
    handleInterruptions: false,
    androidApplyAudioAttributes: false,
    handleAudioSessionActivation: false,
  );

  @override
  Future<void> load(String asset) async {
    await _player.setAsset(asset);
  }

  @override
  Future<void> play() async {
    await _player.seek(Duration.zero);
    // Once played, the player stays "playing" at the end, so the seek alone plays it again. The
    // play future ends with the sound, so a failure there is dropped here rather than left uncaught.
    if (!_player.playing) unawaited(_player.play().onError<Exception>((_, _) {}));
  }

  @override
  Future<void> dispose() => _player.dispose();
}

/// Plays a [Cue]'s sound and buzz, each only while its switch in Settings is on.
///
/// Quiet by design: the sounds sit about 6 dB under the voice clips and never take audio focus,
/// and the buzzes are the phone's own touch feedback, which also follows its system setting.
class FeedbackPlayer {
  FeedbackPlayer({required this._settings, SoundPlayer Function()? newSound})
    : _newSound = newSound ?? JustAudioSound.new;

  /// The gap between a cue's haptics; the wrong sound's second note starts this late.
  static const buzzGap = Duration(milliseconds: 120);

  final SettingsStore _settings;
  final SoundPlayer Function() _newSound;
  final _sounds = <Cue, SoundPlayer>{};
  Future<void>? _loading;

  /// Loads every sound, so the first cue plays without a wait.
  Future<void> preload() => _loading ??= Future.wait(Cue.values.map(_load));

  Future<void> _load(Cue cue) async {
    final sound = _newSound();
    try {
      await sound.load(cue.asset);
      _sounds[cue] = sound;
    } on Exception {
      // A sound that fails to load stays silent; feedback never stops a lesson.
      await sound.dispose();
    }
  }

  Future<void> play(Cue cue) async {
    await Future.wait([if (_settings.sound) _sound(cue), if (_settings.vibration) _buzz(cue)]);
  }

  Future<void> _sound(Cue cue) async {
    await preload();
    try {
      await _sounds[cue]?.play();
    } on Exception {
      // Skipped, as above.
    }
  }

  Future<void> _buzz(Cue cue) async {
    for (final (index, buzz) in cue.buzz.indexed) {
      if (index > 0) await Future<void>.delayed(buzzGap);
      try {
        await buzz();
      } on Exception {
        // Skipped, as above.
      }
    }
  }

  Future<void> dispose() async {
    await _loading;
    await Future.wait(_sounds.values.map((sound) => sound.dispose()));
    _sounds.clear();
  }
}
