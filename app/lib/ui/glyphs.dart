import 'dart:math' as math;

import 'package:flutter/animation.dart';
import 'package:flutter/rendering.dart';

/// A four-point star of radius 1 with pinched sides.
final Path sparklePath = () {
  const w = 0.22;
  return Path()
    ..moveTo(0, -1)
    ..quadraticBezierTo(w, -w, 1, 0)
    ..quadraticBezierTo(w, w, 0, 1)
    ..quadraticBezierTo(-w, w, -1, 0)
    ..quadraticBezierTo(-w, -w, 0, -1)
    ..close();
}();

/// Sparkles flying out from the centre of the box at [progress] (0 to 1):
/// each pops in, drifts out and shrinks away. They paint outside the box.
class SparklesPainter extends CustomPainter {
  SparklesPainter({
    required this.progress,
    required this.colors,
    required this.angles,
    required this.inner,
    required this.travel,
    this.star = 8,
  });

  final double progress;
  final List<Color> colors;

  /// Each sparkle's direction in radians, clockwise from the right.
  final List<double> angles;

  /// Where the sparkles start and how far they fly, from the centre.
  final double inner;
  final double travel;

  /// The largest sparkle's radius.
  final double star;

  final Paint _paint = Paint();

  @override
  void paint(Canvas canvas, Size size) {
    final u = progress;
    if (u <= 0 || u >= 1) return;
    final center = size.center(Offset.zero);
    final out = Curves.easeOutCubic.transform(u);
    final grow = u < 0.35 ? Curves.easeOutBack.transform(u / 0.35) : 1 - Curves.easeIn.transform((u - 0.35) / 0.65);
    for (var i = 0; i < angles.length; i++) {
      // Alternate sparkles fly shorter and smaller, so the ring looks scattered.
      final near = i.isOdd;
      final d = (inner + travel * out) * (near ? 0.8 : 1.0);
      canvas.save();
      canvas.translate(center.dx + math.cos(angles[i]) * d, center.dy + math.sin(angles[i]) * d);
      canvas.rotate((near ? -0.5 : 0.5) * u);
      canvas.scale(star * (near ? 0.72 : 1.0) * grow);
      _paint.color = colors[i % colors.length];
      canvas.drawPath(sparklePath, _paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(SparklesPainter old) =>
      old.progress != progress ||
      old.colors != colors ||
      old.angles != angles ||
      old.inner != inner ||
      old.travel != travel ||
      old.star != star;
}

Paint _stroke(Color color, double width) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

/// Draws [path] from its start up to [drawn] (0 to 1) of its length.
void _drawOn(Canvas canvas, Path path, double drawn, Paint paint) {
  if (drawn <= 0) return;
  if (drawn >= 1) {
    canvas.drawPath(path, paint);
    return;
  }
  for (final metric in path.computeMetrics()) {
    canvas.drawPath(metric.extractPath(0, metric.length * drawn), paint);
  }
}

/// The square the glyphs are drawn in, centred in [size], and its side.
(Offset, double) _square(Size size) {
  final s = size.shortestSide;
  return (Offset((size.width - s) / 2, (size.height - s) / 2), s);
}

/// A tick, drawn on from its short arm up to [drawn].
class CheckPainter extends CustomPainter {
  const CheckPainter({required this.color, this.drawn = 1});

  final Color color;
  final double drawn;

  @override
  void paint(Canvas canvas, Size size) {
    final (o, s) = _square(size);
    final path = Path()
      ..moveTo(o.dx + s * 0.25, o.dy + s * 0.52)
      ..lineTo(o.dx + s * 0.43, o.dy + s * 0.69)
      ..lineTo(o.dx + s * 0.76, o.dy + s * 0.34);
    _drawOn(canvas, path, drawn, _stroke(color, s * 0.13));
  }

  @override
  bool shouldRepaint(CheckPainter old) => old.color != color || old.drawn != drawn;
}

/// A cross, its two strokes drawn on one after the other up to [drawn].
class CrossPainter extends CustomPainter {
  const CrossPainter({required this.color, this.drawn = 1});

  final Color color;
  final double drawn;

  @override
  void paint(Canvas canvas, Size size) {
    final (o, s) = _square(size);
    final paint = _stroke(color, s * 0.13);
    const a = 0.32;
    const b = 0.68;
    _drawOn(
      canvas,
      Path()
        ..moveTo(o.dx + s * a, o.dy + s * a)
        ..lineTo(o.dx + s * b, o.dy + s * b),
      drawn * 2,
      paint,
    );
    _drawOn(
      canvas,
      Path()
        ..moveTo(o.dx + s * b, o.dy + s * a)
        ..lineTo(o.dx + s * a, o.dy + s * b),
      drawn * 2 - 1,
      paint,
    );
  }

  @override
  bool shouldRepaint(CrossPainter old) => old.color != color || old.drawn != drawn;
}

/// A play triangle with rounded corners, nudged right so it looks centred.
class PlayPainter extends CustomPainter {
  const PlayPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final (o, s) = _square(size);
    final path = Path()
      ..moveTo(o.dx + s * 0.38, o.dy + s * 0.28)
      ..lineTo(o.dx + s * 0.38, o.dy + s * 0.72)
      ..lineTo(o.dx + s * 0.75, o.dy + s * 0.5)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
    canvas.drawPath(path, _stroke(color, s * 0.1));
  }

  @override
  bool shouldRepaint(PlayPainter old) => old.color != color;
}

/// A padlock. [open] (0 to 1) lifts the shackle out of the body and swings
/// it aside; the keyhole is cut in [hole].
class LockPainter extends CustomPainter {
  const LockPainter({required this.color, required this.hole, this.open = 0});

  final Color color;
  final Color hole;
  final double open;

  @override
  void paint(Canvas canvas, Size size) {
    final (o, s) = _square(size);
    canvas.save();
    canvas.translate(o.dx, o.dy);
    canvas.save();
    // The shackle swings about its right leg as it lifts.
    final pivot = Offset(s * 0.64, s * 0.47);
    canvas.translate(pivot.dx, pivot.dy - s * 0.12 * open);
    canvas.rotate(0.35 * open);
    canvas.translate(-pivot.dx, -pivot.dy);
    final shackle = Path()
      ..moveTo(s * 0.36, s * 0.5)
      ..lineTo(s * 0.36, s * 0.36)
      ..arcToPoint(Offset(s * 0.64, s * 0.36), radius: Radius.circular(s * 0.14))
      ..lineTo(s * 0.64, s * 0.5);
    canvas.drawPath(shackle, _stroke(color, s * 0.09));
    canvas.restore();
    final body = RRect.fromLTRBR(s * 0.25, s * 0.46, s * 0.75, s * 0.84, Radius.circular(s * 0.1));
    canvas.drawRRect(body, Paint()..color = color);
    final paint = Paint()..color = hole;
    canvas.drawCircle(Offset(s * 0.5, s * 0.62), s * 0.05, paint);
    canvas.drawRRect(RRect.fromLTRBR(s * 0.485, s * 0.62, s * 0.515, s * 0.72, Radius.circular(s * 0.015)), paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(LockPainter old) => old.color != color || old.hole != hole || old.open != open;
}

/// The streak flame in a 100 x 120 box: [outer] outside, [middle] inside,
/// a pale [core]. Unlit, the whole flame is [outer].
class FlamePainter extends CustomPainter {
  FlamePainter({required this.outer, this.middle, this.core});

  final Color outer;
  final Color? middle;
  final Color? core;

  static const box = Size(100, 120);

  static final _outer = Path()
    ..moveTo(52, 2)
    ..cubicTo(60, 24, 88, 40, 90, 72)
    ..cubicTo(92, 100, 74, 118, 50, 118)
    ..cubicTo(26, 118, 8, 100, 10, 76)
    ..cubicTo(11, 60, 20, 48, 30, 40)
    ..cubicTo(30, 52, 34, 60, 42, 64)
    ..cubicTo(38, 42, 42, 20, 52, 2)
    ..close();
  static final _middle = Path()
    ..moveTo(54, 44)
    ..cubicTo(60, 58, 74, 68, 74, 86)
    ..cubicTo(74, 102, 64, 112, 50, 112)
    ..cubicTo(36, 112, 26, 102, 26, 88)
    ..cubicTo(26, 76, 33, 68, 40, 64)
    ..cubicTo(40, 72, 44, 78, 50, 80)
    ..cubicTo(47, 66, 49, 54, 54, 44)
    ..close();
  static final _core = Path()
    ..moveTo(50, 78)
    ..cubicTo(56, 86, 62, 92, 62, 99)
    ..cubicTo(62, 106, 57, 111, 50, 111)
    ..cubicTo(43, 111, 38, 106, 38, 99)
    ..cubicTo(38, 92, 44, 86, 50, 78)
    ..close();

  final Paint _paint = Paint();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / box.width, size.height / box.height);
    canvas.drawPath(_outer, _paint..color = outer);
    if (middle case final middle?) canvas.drawPath(_middle, _paint..color = middle);
    if (core case final core?) canvas.drawPath(_core, _paint..color = core);
    canvas.restore();
  }

  @override
  bool shouldRepaint(FlamePainter old) => old.outer != outer || old.middle != middle || old.core != core;
}
