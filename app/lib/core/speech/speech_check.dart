import 'package:equatable/equatable.dart';

/// What one try at saying a phrase came to.
sealed class Hearing extends Equatable {
  const Hearing();

  @override
  List<Object?> get props => [];
}

/// The recognizer's guesses at what was said, its best first.
final class Heard extends Hearing {
  const Heard(this.guesses);

  final List<String> guesses;

  @override
  List<Object?> get props => [guesses];
}

/// Nothing to judge: no speech, nothing the recognizer could match, or a hiccup worth another try.
final class HeardNothing extends Hearing {
  const HeardNothing();
}

/// The recognizer couldn't be reached: no connection, or its service failing.
final class SpeechOffline extends Hearing {
  const SpeechOffline();
}

/// The microphone was refused.
final class SpeechDenied extends Hearing {
  const SpeechDenied();
}

/// The recognizer can't check Sinhala now: the phone has none, none for Sinhala, or it failed.
final class SpeechUnavailable extends Hearing {
  const SpeechUnavailable();
}

/// Speak and check on this phone: the learner's switch, the network, the microphone and the recognizer.
abstract interface class SpeechCheck {
  /// Whether a lesson starting now asks Say questions: Speaking practice is on and the phone is online.
  Future<bool> offered();

  /// Whether the microphone is allowed already; never asks.
  Future<bool> allowed();

  /// Listens for one try in Sinhala, asking for the microphone first when it isn't allowed yet. [onLevel] gets the
  /// voice's loudness, 0 to 1, while it listens.
  Future<Hearing> listen({void Function(double level)? onLevel});

  /// Stops listening early: the try is judged on what was heard so far.
  Future<void> stop();

  /// Abandons the try, which ends as heard nothing.
  Future<void> cancel();

  /// Turns Speaking practice off, as when the microphone is refused.
  Future<void> turnOff();
}
