import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/widgets.dart';

import 'package:kiyo/app/motion.dart';
import 'package:kiyo/app/theme.dart';
import 'package:kiyo/ui/motion_clock.dart';

/// The lesson's thick, rounded progress bar. When [value] goes up, the fill
/// grows [delay] later and a shine runs along it (the progress motion); with
/// reduced motion it just shows the new value.
class LessonProgressBar extends StatefulWidget {
  const LessonProgressBar({
    super.key,
    required this.value,
    this.height = 16,
    this.delay = Motion.progressDelay,
    this.semanticsLabel,
  });

  /// From 0 to 1.
  final double value;
  final double height;
  final Duration delay;
  final String? semanticsLabel;

  @override
  State<LessonProgressBar> createState() => _LessonProgressBarState();
}

class _LessonProgressBarState extends State<LessonProgressBar> with SingleTickerProviderStateMixin {
  late final MotionClock _clock = MotionClock(vsync: this, length: _length);
  late double _from = _clamped;
  late double _to = _clamped;
  bool _shine = false;

  double get _clamped => widget.value.clamp(0.0, 1.0);

  Duration get _length {
    final fill = widget.delay + Motion.progressFill;
    final shine = widget.delay + Motion.progressShineDelay + Motion.progressShine;
    return fill > shine ? fill : shine;
  }

  // Where the fill is now, so a new value carries on from there.
  double _shown(Duration t) =>
      lerpDouble(_from, _to, Motion.progressFillCurve.transform(beat(t, widget.delay, Motion.progressFill)))!;

  @override
  void didUpdateWidget(LessonProgressBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_clamped == _to) return;
    _from = _shown(_clock.elapsed);
    _to = _clamped;
    _shine = _to > _from;
    if (MediaQuery.disableAnimationsOf(context)) {
      _clock.settle();
    } else {
      _clock.start();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) _clock.settle();
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = KiyoColors.of(context);
    return Semantics(
      label: widget.semanticsLabel,
      value: '${(_to * 100).round()}%',
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _BarPainter(
              clock: _clock,
              from: _from,
              to: _to,
              shine: _shine,
              delay: widget.delay,
              fill: c.teal.color,
              track: c.sunken,
            ),
          ),
        ),
      ),
    );
  }
}

class _BarPainter extends CustomPainter {
  _BarPainter({
    required this.clock,
    required this.from,
    required this.to,
    required this.shine,
    required this.delay,
    required this.fill,
    required this.track,
  }) : super(repaint: clock.listenable);

  final MotionClock clock;
  final double from;
  final double to;
  final bool shine;
  final Duration delay;
  final Color fill;
  final Color track;

  static const _stripe = Color(0x52FFFFFF);
  static const _shineColor = Color(0x8CFFFFFF);

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock.elapsed;
    final h = size.height;
    final r = Radius.circular(h / 2);
    canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & size, r), Paint()..color = track);
    final v = lerpDouble(from, to, Motion.progressFillCurve.transform(beat(t, delay, Motion.progressFill)))!;
    if (v <= 0) return;
    // Never thinner than a dot, so the first step shows.
    final w = math.max(h, size.width * v);
    final bar = RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, w, h), r);
    canvas.drawRRect(bar, Paint()..color = fill);
    // A highlight stripe makes the fill read as a rounded, lit tube.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(h * 0.42, h * 0.2, math.max(0, w - h * 0.84), h * 0.24),
        Radius.circular(h * 0.12),
      ),
      Paint()..color = _stripe,
    );
    if (!shine) return;
    final s = Motion.progressShineCurve.transform(beat(t, delay + Motion.progressShineDelay, Motion.progressShine));
    if (s <= 0 || s >= 1) return;
    canvas.save();
    canvas.clipRRect(bar);
    final x = -h * 1.6 + (w + h * 3.2) * s;
    final band = Path()
      ..moveTo(x, h)
      ..lineTo(x + h * 0.7, 0)
      ..lineTo(x + h * 1.6, 0)
      ..lineTo(x + h * 0.9, h)
      ..close();
    canvas.drawPath(band, Paint()..color = _shineColor);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BarPainter old) =>
      old.clock != clock ||
      old.from != from ||
      old.to != to ||
      old.shine != shine ||
      old.delay != delay ||
      old.fill != fill ||
      old.track != track;
}
