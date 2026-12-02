import 'dart:async';

import 'package:just_audio/just_audio.dart';

import 'package:kiyo/core/audio/clip_player.dart';
import 'package:kiyo/core/content/content.dart';

/// The just_audio calls [JustAudioClipPlayer] makes, behind a seam so its logic runs in unit tests.
abstract interface class ClipEngine {
  Future<void> setAsset(String asset);

  Future<void> seek(Duration position);

  Future<void> setSpeed(double speed);

  /// Starts playback; the future ends with it.
  Future<void> play();

  Future<void> pause();

  Stream<Duration> get position;

  Stream<PlayerState> get state;

  Future<void> dispose();
}

class JustAudioEngine implements ClipEngine {
  final _player = AudioPlayer();

  @override
  Future<void> setAsset(String asset) async {
    await _player.setAsset(asset);
  }

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  /// Keeps the pitch, so the slow button sounds like slower speech, not a lower voice.
  @override
  Future<void> setSpeed(double speed) => _player.setSpeed(speed);

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Stream<Duration> get position => _player.positionStream;

  @override
  Stream<PlayerState> get state => _player.playerStateStream;

  @override
  Future<void> dispose() => _player.dispose();
}

/// Plays the voice clips through one just_audio player.
class JustAudioClipPlayer implements ClipPlayer {
  JustAudioClipPlayer({ClipEngine? engine}) : _engine = engine ?? JustAudioEngine();

  final ClipEngine _engine;

  /// The clip in the player, so a replay seeks instead of loading it again.
  String? _loaded;

  /// Counts plays and stops, so one overtaken while its clip loads stays silent.
  var _calls = 0;

  @override
  Future<void> play(Clip clip, {double speed = 1}) async {
    final call = ++_calls;
    bool current() => call == _calls;
    try {
      await _engine.pause();
      if (_loaded == clip.asset) {
        await _engine.seek(Duration.zero);
      } else {
        _loaded = null;
        await _engine.setAsset(clip.asset);
        if (current()) _loaded = clip.asset;
      }
      if (current()) await _engine.setSpeed(speed);
      // The play future ends with the clip, so a failure there is dropped here rather than left uncaught.
      if (current()) unawaited(_engine.play().onError<Exception>((_, _) {}));
    } on Exception {
      // A clip that fails to load stays silent; audio never stops a lesson.
    }
  }

  @override
  Future<void> stop() {
    _calls++;
    return _engine.pause();
  }

  @override
  Stream<Duration> get position => _engine.position;

  /// just_audio stays "playing" at a clip's end until paused; here a finished clip is not playing.
  @override
  Stream<bool> get playing => _engine.state
      .map(
        (state) =>
            state.playing &&
            state.processingState != ProcessingState.idle &&
            state.processingState != ProcessingState.completed,
      )
      .distinct();

  @override
  Future<void> dispose() {
    _calls++;
    return _engine.dispose();
  }
}
