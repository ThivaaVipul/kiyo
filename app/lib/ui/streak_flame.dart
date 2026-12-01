import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import 'package:kiyo/app/motion.dart';
import 'package:kiyo/app/theme.dart';
import 'package:kiyo/ui/glyphs.dart';
import 'package:kiyo/ui/motion_clock.dart';

/// The streak: a flame and its count. When [count] goes up (or on first show
/// when [from] is lower), the flame flares on a spring, sparkles pop and the
/// count rolls up (the streak motion). Unlit, the flame is grey: no lesson
/// today yet.
class StreakFlame extends StatefulWidget {
  const StreakFlame({
    super.key,
    required this.count,
    this.from,
    this.label,
    this.lit = true,
    this.size = 28,
    this.style,
  });

  final int count;

  /// On first show, count up from here, such as yesterday's streak.
  final int? from;

  /// The words around the number, such as "3 days"; the bare number when null.
  final String Function(int count)? label;
  final bool lit;

  /// The flame's height at normal text size; the text follows [style] or the theme's title.
  final double size;
  final TextStyle? style;

  @override
  State<StreakFlame> createState() => _StreakFlameState();
}

class _StreakFlameState extends State<StreakFlame> with SingleTickerProviderStateMixin {
  late final MotionClock _clock = MotionClock(vsync: this, length: Motion.streakTotal);
  late int _previous = widget.from ?? widget.count;
  bool _started = false;

  // Swells, then springs back past rest and settles.
  static final _settle = SpringSimulation(Motion.streakFlareSpring, 1, 0, 0);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.disableAnimationsOf(context);
    if (still) {
      _clock.settle();
    } else if (!_started && _previous < widget.count) {
      _clock.start();
    }
    _started = true;
  }

  @override
  void didUpdateWidget(StreakFlame oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.count == oldWidget.count) return;
    _previous = oldWidget.count;
    if (widget.count > _previous && !MediaQuery.disableAnimationsOf(context)) {
      _clock.start();
    } else {
      _clock.settle();
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  String _text(int n) => widget.label?.call(n) ?? '$n';

  @override
  Widget build(BuildContext context) {
    final c = KiyoColors.of(context);
    final style =
        widget.style ?? Theme.of(context).textTheme.titleLarge!.copyWith(color: widget.lit ? c.coral.ink : c.inkSoft);
    return Semantics(
      label: _text(widget.count),
      excludeSemantics: true,
      child: AnimatedBuilder(animation: _clock.listenable, builder: (context, _) => _frame(c, style, _clock.elapsed)),
    );
  }

  Widget _frame(KiyoColors c, TextStyle style, Duration t) {
    final playing = _clock.running && widget.lit;
    final flare = !playing
        ? 0.0
        : t < Motion.streakFlare
        ? Motion.streakFlareCurve.transform(beat(t, Duration.zero, Motion.streakFlare))
        : _settle.x(seconds(t - Motion.streakFlare));
    final flicker = beat(t, Duration.zero, Motion.streakSparkle);
    final tilt = playing ? 0.1 * math.sin(4 * math.pi * flicker) * (1 - flicker) : 0.0;
    final roll = playing ? Motion.streakRollCurve.transform(beat(t, Motion.streakRollDelay, Motion.streakRoll)) : 1.0;
    // The flame grows with large text, but less than the text, so it stays a mark.
    final size = widget.size * (MediaQuery.textScalerOf(context).scale(widget.size) / widget.size).clamp(1.0, 1.5);
    final width = size * FlamePainter.box.width / FlamePainter.box.height;
    final unlit = c.muted.withValues(alpha: 0.45);

    final flame = SizedBox(
      width: width,
      height: size,
      child: CustomPaint(
        foregroundPainter: SparklesPainter(
          progress: playing ? flicker : 0,
          colors: [c.mango.color, c.coral.color, c.mango.color, c.mango.pale],
          angles: const [-2.5, -1.95, -1.15, -0.6],
          inner: size * 0.5,
          travel: size * 0.45,
          star: size * 0.2,
        ),
        child: Transform.rotate(
          angle: tilt,
          alignment: Alignment.bottomCenter,
          child: Transform.scale(
            scale: 1 + 0.22 * flare,
            alignment: Alignment.bottomCenter,
            child: CustomPaint(
              painter: widget.lit
                  ? FlamePainter(outer: c.coral.color, middle: c.mango.color, core: c.mango.pale)
                  : FlamePainter(outer: unlit),
            ),
          ),
        ),
      ),
    );

    final now = _text(widget.count);
    final count = roll == 1
        ? Text(now, style: style)
        : _Roll(from: _text(_previous), to: now, roll: roll, style: style);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        flame,
        SizedBox(width: size * 0.3),
        Flexible(child: count),
      ],
    );
  }
}

/// The count rolling from [from] to [to]: the words both share stay still,
/// and only the part that changes (the number) slides up and out as the new
/// one slides in.
class _Roll extends StatelessWidget {
  const _Roll({required this.from, required this.to, required this.roll, required this.style});

  final String from;
  final String to;
  final double roll;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final (head, old, fresh, tail) = splitChange(from, to);
    return Wrap(
      children: [
        if (head.isNotEmpty) Text(head, style: style),
        ClipRect(
          child: Stack(
            children: [
              FractionalTranslation(
                translation: Offset(0, -roll),
                child: Opacity(
                  opacity: (1 - roll).clamp(0.0, 1.0),
                  child: Text(old, style: style),
                ),
              ),
              FractionalTranslation(
                translation: Offset(0, 1 - roll),
                child: Opacity(
                  opacity: roll.clamp(0.0, 1.0),
                  child: Text(fresh, style: style),
                ),
              ),
            ],
          ),
        ),
        if (tail.isNotEmpty) Text(tail, style: style),
      ],
    );
  }
}

/// Splits two labels into the words they share at the start, the part of
/// each that differs, and the words they share at the end. Cuts fall only
/// at spaces, so no word is split.
@visibleForTesting
(String, String, String, String) splitChange(String a, String b) {
  bool space(String s, int i) => s[i].trim().isEmpty;
  var start = 0;
  while (start < a.length && start < b.length && a[start] == b[start]) {
    start++;
  }
  while (start > 0 && !space(a, start - 1)) {
    start--;
  }
  var end = 0;
  while (end < a.length - start && end < b.length - start && a[a.length - 1 - end] == b[b.length - 1 - end]) {
    end++;
  }
  while (end > 0 && !space(a, a.length - end)) {
    end--;
  }
  return (
    a.substring(0, start),
    a.substring(start, a.length - end),
    b.substring(start, b.length - end),
    a.substring(a.length - end),
  );
}
