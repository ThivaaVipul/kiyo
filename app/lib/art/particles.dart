import 'dart:math' as math;

import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

import 'package:kiyo/app/motion.dart';
import 'package:kiyo/art/character_style.dart';
import 'package:kiyo/art/rig.dart';

// Confetti physics in stage units: strong drag so the burst pops out, then
// a steady terminal fall so pieces drift down and clear the character.
const _drag = 3.4;
const _fall = 210.0;
const _fadeTime = 0.45;
const _growTime = 0.07;

/// A seeded confetti and sparkle burst around a character with [rig], in the
/// colours of [style]. Positions are closed-form in time, so any frame can be
/// drawn directly and renders are deterministic.
class Burst {
  Burst({required int seed, required Rig rig, CharacterStyle style = CharacterStyle.standard}) {
    final chest = Stage.artOrigin + rig.chest;
    final head = Stage.artOrigin + rig.headCenter;
    final r = math.Random(seed);
    double range(double a, double b) => a + (b - a) * r.nextDouble();
    final life = Motion.burstLife.inMicroseconds / 1e6;
    for (var i = 0; i < 64; i++) {
      final front = i % 10 < 3;
      final side = r.nextBool() ? 1.0 : -1.0;
      // Back pieces fountain up from behind the body; front pieces leave
      // from the shoulders sideways, so none cross the face.
      final angle = front ? -math.pi / 2 + side * range(0.55, 1.35) : range(-math.pi * 0.84, -math.pi * 0.16);
      final start = front
          ? chest + Offset(side * range(70, 110), range(-10, 30))
          : chest + Offset(range(-70, 70), range(-50, 20));
      final width = range(14, 22);
      _confetti.add(
        _Confetto(
          start: start,
          velocity: Offset(math.cos(angle), math.sin(angle)) * (front ? range(620, 1100) : range(780, 1350)),
          angle: range(0, math.pi),
          spin: range(-7, 7),
          flipRate: range(5, 11),
          flipPhase: range(0, math.pi),
          sway: range(6, 16),
          swayRate: range(4, 8),
          swayPhase: range(0, 2 * math.pi),
          size: Size(width, width * range(0.5, 0.62)),
          dot: r.nextDouble() < 0.25,
          color: style.confetti[r.nextInt(style.confetti.length)],
          life: range(life * 0.7, life),
          front: front,
        ),
      );
    }
    final sparkleLife = Motion.sparkleLife.inMicroseconds / 1e6;
    for (var i = 0; i < 12; i++) {
      // Side sparkles twinkle during the jump; ones above the head wait for
      // the landing, so the lifted head never runs into them.
      final above = i >= 8;
      final side = r.nextBool() ? 1.0 : -1.0;
      final angle = above ? -math.pi / 2 + range(-0.6, 0.6) : -math.pi / 2 + side * range(1.0, 1.75);
      _sparkles.add(
        _Sparkle(
          at: head + Offset(math.cos(angle), math.sin(angle)) * range(178, 235),
          delay: above ? range(0.55, 0.95) : range(0, 0.5),
          life: range(sparkleLife * 0.85, sparkleLife * 1.15),
          size: range(11, 19),
          spin: range(-0.8, 0.8),
          color: style.sparkles[r.nextInt(style.sparkles.length)],
        ),
      );
    }
  }

  final _confetti = <_Confetto>[];
  final _sparkles = <_Sparkle>[];
  final Paint _paint = Paint();

  /// Draws the burst [t] seconds after it fired. Back pieces go behind the
  /// character, front pieces and sparkles in front of it.
  void paint(Canvas canvas, double t, {required bool front}) {
    if (t < 0) return;
    final e = math.exp(-_drag * t);
    for (final c in _confetti) {
      if (c.front != front || t > c.life) continue;
      final x =
          c.start.dx +
          c.velocity.dx / _drag * (1 - e) +
          c.sway * math.sin(c.swayRate * t + c.swayPhase) * math.min(1, t * 2);
      final y = c.start.dy + _fall * t + (c.velocity.dy - _fall) / _drag * (1 - e);
      final fade = ((c.life - t) / _fadeTime).clamp(0.0, 1.0);
      final grow = (t / _growTime).clamp(0.0, 1.0);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(c.angle + c.spin * t);
      // Flattening one axis back and forth reads as a piece tumbling in 3D.
      canvas.scale(grow * math.cos(c.flipPhase + c.flipRate * t), grow);
      _paint.color = c.color.withValues(alpha: fade);
      if (c.dot) {
        canvas.drawCircle(Offset.zero, c.size.width * 0.4, _paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: c.size.width, height: c.size.height),
            const Radius.circular(2),
          ),
          _paint,
        );
      }
      canvas.restore();
    }
    if (!front) return;
    for (final s in _sparkles) {
      final age = t - s.delay;
      if (age < 0 || age > s.life) continue;
      final u = age / s.life;
      final k = u < 0.4 ? Curves.easeOutBack.transform(u / 0.4) : 1 - Curves.easeIn.transform((u - 0.4) / 0.6);
      canvas.save();
      canvas.translate(s.at.dx, s.at.dy);
      canvas.rotate(s.spin * u);
      canvas.scale(s.size * k);
      _paint.color = s.color;
      canvas.drawPath(_star, _paint);
      canvas.restore();
    }
  }

  /// Seconds until the last piece is gone.
  late final double duration = [
    ..._confetti.map((c) => c.life),
    ..._sparkles.map((s) => s.delay + s.life),
  ].reduce(math.max);

  // Four-point star of radius 1 with pinched sides.
  static final Path _star = () {
    const w = 0.2;
    return Path()
      ..moveTo(0, -1)
      ..quadraticBezierTo(w, -w, 1, 0)
      ..quadraticBezierTo(w, w, 0, 1)
      ..quadraticBezierTo(-w, w, -1, 0)
      ..quadraticBezierTo(-w, -w, 0, -1)
      ..close();
  }();
}

class _Confetto {
  _Confetto({
    required this.start,
    required this.velocity,
    required this.angle,
    required this.spin,
    required this.flipRate,
    required this.flipPhase,
    required this.sway,
    required this.swayRate,
    required this.swayPhase,
    required this.size,
    required this.dot,
    required this.color,
    required this.life,
    required this.front,
  });

  final Offset start;
  final Offset velocity;
  final double angle;
  final double spin;
  final double flipRate;
  final double flipPhase;
  final double sway;
  final double swayRate;
  final double swayPhase;
  final Size size;
  final bool dot;
  final Color color;
  final double life;
  final bool front;
}

class _Sparkle {
  _Sparkle({
    required this.at,
    required this.delay,
    required this.life,
    required this.size,
    required this.spin,
    required this.color,
  });

  final Offset at;
  final double delay;
  final double life;
  final double size;
  final double spin;
  final Color color;
}

/// Paints one layer of a [Burst] in stage units, repainting on [time].
class BurstPainter extends CustomPainter {
  BurstPainter({required this.burst, required this.time, required this.front}) : super(repaint: time);

  final Burst burst;
  final ValueListenable<double> time;
  final bool front;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / Stage.size.width);
    burst.paint(canvas, time.value, front: front);
    canvas.restore();
  }

  @override
  bool shouldRepaint(BurstPainter oldDelegate) =>
      oldDelegate.burst != burst || oldDelegate.time != time || oldDelegate.front != front;
}
