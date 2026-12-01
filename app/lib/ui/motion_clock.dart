import 'package:flutter/widgets.dart';

/// How far through a beat that starts at [start] and lasts [length] the time
/// [t] is: 0 before it, 1 after it, linear in between.
double beat(Duration t, Duration start, Duration length) {
  if (length <= Duration.zero) return t >= start ? 1 : 0;
  return ((t - start).inMicroseconds / length.inMicroseconds).clamp(0.0, 1.0);
}

double seconds(Duration d) => d.inMicroseconds / Duration.microsecondsPerSecond;

/// A one-shot clock for a motion. [elapsed] runs from zero to [length] once
/// started and rests at [length] otherwise, so a widget drawn from it shows
/// its settled state unless a motion is playing. Every pose is a function of
/// [elapsed], so any frame renders the same way twice.
class MotionClock {
  MotionClock({required TickerProvider vsync, required this.length})
    : _controller = AnimationController(vsync: vsync, duration: length, value: 1);

  final Duration length;
  final AnimationController _controller;

  Listenable get listenable => _controller;

  Duration get elapsed => length * _controller.value;

  bool get running => _controller.isAnimating;

  void start() => _controller.forward(from: 0);

  /// Jumps to the settled state, for reduced motion.
  void settle() {
    _controller.stop();
    _controller.value = 1;
  }

  void dispose() => _controller.dispose();
}
