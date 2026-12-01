import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/art/cast.dart';
import 'package:kiyo/art/character_style.dart';
import 'package:kiyo/art/particles.dart';
import 'package:kiyo/art/rig.dart';

/// Records where each particle is drawn and in what colour (ARGB, opaque);
/// ignores the rest.
class _RecordingCanvas implements Canvas {
  final draws = <(String, Offset)>[];
  final colors = <int>{};
  Offset _at = Offset.zero;

  void _add(String kind, Paint paint) {
    draws.add((kind, _at));
    colors.add(paint.color.withValues(alpha: 1).toARGB32());
  }

  @override
  void translate(double dx, double dy) => _at = Offset(dx, dy);

  @override
  void drawRRect(RRect rrect, Paint paint) => _add('confetti', paint);

  @override
  void drawCircle(Offset c, double radius, Paint paint) => _add('confetti', paint);

  @override
  void drawPath(Path path, Paint paint) => _add('sparkle', paint);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

final _kavya = castRigs['kavya']!;

_RecordingCanvas _paint(Burst burst, double t, {required bool front}) {
  final canvas = _RecordingCanvas();
  burst.paint(canvas, t, front: front);
  return canvas;
}

List<(String, Offset)> _draws(Burst burst, double t, {required bool front}) => _paint(burst, t, front: front).draws;

void main() {
  test('a seed always gives the same burst', () {
    for (final t in [0.1, 0.5, 1.2]) {
      expect(
        _draws(Burst(seed: 5, rig: _kavya), t, front: false),
        _draws(Burst(seed: 5, rig: _kavya), t, front: false),
      );
    }
    expect(
      _draws(Burst(seed: 5, rig: _kavya), 0.5, front: false),
      isNot(_draws(Burst(seed: 6, rig: _kavya), 0.5, front: false)),
    );
  });

  test('pops right away, splits into layers, and is gone after it ends', () {
    final burst = Burst(seed: 1, rig: _kavya);
    expect(_draws(burst, 0.05, front: false), isNotEmpty);
    expect(_draws(burst, 0.05, front: true), isNotEmpty);
    expect(
      _draws(burst, 0.3, front: false).where((d) => d.$1 == 'sparkle'),
      isEmpty,
      reason: 'sparkles belong to the front layer',
    );
    expect(burst.duration, lessThanOrEqualTo(2.2));
    expect(_draws(burst, burst.duration + 0.01, front: false), isEmpty);
    expect(_draws(burst, burst.duration + 0.01, front: true), isEmpty);
  });

  test('front confetti never crosses the face, even mid-jump', () {
    // Kavya's face in stage units, stretched up by the jump height.
    final face = const Rect.fromLTRB(118, 94 - 72, 282, 282).shift(Stage.artOrigin);
    for (var seed = 0; seed < 20; seed++) {
      final burst = Burst(seed: seed, rig: _kavya);
      for (var t = 0.0; t < burst.duration; t += 1 / 60) {
        for (final (kind, at) in _draws(burst, t, front: true)) {
          if (kind != 'confetti') continue;
          expect(face.contains(at), isFalse, reason: 'seed $seed at ${t}s');
        }
      }
    }
  });

  test('bursts from the rig: a character with a lower chest throws from lower down', () {
    final low = Rig(
      base: _kavya.base,
      neck: _kavya.neck,
      shoulderLeft: _kavya.shoulderLeft,
      shoulderRight: _kavya.shoulderRight,
      eyeLine: _kavya.eyeLine,
      browLeft: _kavya.browLeft,
      browRight: _kavya.browRight,
      mouth: _kavya.mouth,
      chest: _kavya.chest + const Offset(0, 40),
      headCenter: _kavya.headCenter,
      shadow: _kavya.shadow,
    );
    // Before the pieces move, each sits where it started.
    final a = _draws(Burst(seed: 3, rig: _kavya), 0, front: false);
    final b = _draws(Burst(seed: 3, rig: low), 0, front: false);
    expect(b.length, a.length);
    for (var i = 0; i < a.length; i++) {
      expect(b[i].$2.dx, closeTo(a[i].$2.dx, 1e-9));
      expect(b[i].$2.dy, closeTo(a[i].$2.dy + 40, 1e-9));
    }
  });

  test('draws only in the style colours', () {
    const style = CharacterStyle(
      shadow: Color(0xFF000000),
      confetti: [Color(0xFF112233), Color(0xFF445566)],
      sparkles: [Color(0xFF778899)],
    );
    final burst = Burst(seed: 2, rig: _kavya, style: style);
    final colors = <int>{};
    for (var t = 0.0; t < burst.duration; t += 0.05) {
      for (final front in [false, true]) {
        colors.addAll(_paint(burst, t, front: front).colors);
      }
    }
    expect(colors, {
      for (final color in [...style.confetti, ...style.sparkles]) color.toARGB32(),
    });
  });
}
