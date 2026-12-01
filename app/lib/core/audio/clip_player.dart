import 'package:kiyo/core/content/content.dart';

/// Plays the voice clips. One clip at a time: a new play stops the last.
abstract interface class ClipPlayer {
  /// [speed] 0.75 is the slow button; pitch is kept.
  Future<void> play(Clip clip, {double speed = 1});

  Future<void> stop();

  /// The playing clip's position, which drives the speaker's mouth track.
  Stream<Duration> get position;

  Stream<bool> get playing;

  Future<void> dispose();
}
