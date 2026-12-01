import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/app/motion.dart';
import 'package:kiyo/art/motions.dart';
import 'package:kiyo/art/mouth_track.dart';
import 'package:kiyo/art/pose.dart';

Duration _ms(num ms) => Duration(microseconds: (ms * 1000).round());

/// Frames of a 30 fps clock up to [seconds].
Iterable<Duration> _frames(double seconds) sync* {
  for (var i = 0; i <= seconds * 30; i++) {
    yield _ms(i * 1000 / 30);
  }
}

void _expectSamePose(CharacterPose a, CharacterPose b) {
  // Springs leave a residue far below a pixel.
  const eps = 1e-3;
  expect(a.lift, closeTo(b.lift, eps));
  expect(a.scaleX, closeTo(b.scaleX, eps));
  expect(a.scaleY, closeTo(b.scaleY, eps));
  expect(a.headTilt, closeTo(b.headTilt, eps));
  expect(a.headShift.dy, closeTo(b.headShift.dy, eps));
  expect(a.armLeft, closeTo(b.armLeft, eps));
  expect(a.armRight, closeTo(b.armRight, eps));
  expect(a.browRaise, closeTo(b.browRaise, eps));
  expect(a.browTilt, closeTo(b.browTilt, eps));
  expect(a.eyes, b.eyes);
  expect(a.mouth, b.mouth);
}

void main() {
  group('blinks', () {
    List<(int, int)> blinkSpans(int seed, double seconds) {
      final schedule = BlinkSchedule(seed);
      final spans = <(int, int)>[];
      int? start;
      // Sample every millisecond so short blinks cannot slip between frames.
      for (var ms = 0; ms <= seconds * 1000; ms++) {
        final shut = schedule.closureAt(_ms(ms)) > 0;
        if (shut && start == null) start = ms;
        if (!shut && start != null) {
          spans.add((start, ms));
          start = null;
        }
      }
      return spans;
    }

    test('are seeded: same seed, same blinks', () {
      expect(blinkSpans(3, 30), blinkSpans(3, 30));
      expect(blinkSpans(3, 30), isNot(blinkSpans(4, 30)));
    });

    test('are quick and come at natural, varied gaps', () {
      final spans = blinkSpans(1, 60);
      expect(spans.first.$1, inInclusiveRange(690, 710));
      for (final (start, end) in spans) {
        expect(end - start, inInclusiveRange(120, 150));
      }
      final gaps = [for (var i = 1; i < spans.length; i++) spans[i].$1 - spans[i - 1].$1];
      for (final gap in gaps) {
        final paired = (gap - Motion.doubleBlinkGap.inMilliseconds).abs() <= 1;
        final normal = gap >= Motion.blinkGapMin.inMilliseconds - 1 && gap <= Motion.blinkGapMax.inMilliseconds + 1;
        expect(paired || normal, isTrue, reason: 'gap $gap ms');
      }
      expect(gaps.toSet().length, greaterThan(gaps.length ~/ 2));
    });

    test('shut the eyes fully mid-blink', () {
      final schedule = BlinkSchedule(1);
      final mid = Motion.firstBlink + Motion.blink * 0.4;
      expect(schedule.closureAt(mid), 1);
    });
  });

  test('idle breathes gently', () {
    final blinks = BlinkSchedule(1);
    final scales = [for (final t in _frames(Motion.breathPeriod.inMilliseconds / 1000)) idlePose(t, blinks).scaleY];
    final range = scales.reduce(math.max) - scales.reduce(math.min);
    expect(range, inInclusiveRange(0.02, 0.04));
  });

  group('talk', () {
    final track = MouthTrack.fromDigits('0123321020');
    final idle = idlePose(Duration.zero, BlinkSchedule(1));

    test('the mouth follows the track, one frame ahead of the sound', () {
      for (final position in _frames(0.5)) {
        final pose = talkPose(idle, track: track, position: position);
        expect(pose.mouth, MouthShape.values[track.shapeAt(position + Motion.mouthLead)], reason: 'at $position');
      }
    });

    test('closed before and after the clip, with no nod left over', () {
      final after = talkPose(idle, track: track, position: _ms(2000));
      expect(after.mouth, MouthShape.closed);
      expect(after.headShift.dy, closeTo(idle.headShift.dy, 1e-9));
      expect(after.headTilt, closeTo(idle.headTilt, 1e-9));
    });

    test('the head nods down with the voice', () {
      final quiet = talkPose(idle, track: track, position: Duration.zero);
      final loud = talkPose(idle, track: track, position: _ms(190));
      expect(loud.headShift.dy, greaterThan(quiet.headShift.dy + 2));
    });
  });

  group('cheer', () {
    const rest = CharacterPose.rest;

    test('crouches before the jump', () {
      final pose = cheerPose(rest, Motion.cheerCrouch - _ms(1));
      expect(pose.scaleY, lessThan(0.92));
      expect(pose.lift, 0);
    });

    test('peaks mid-air with arms up and a happy face', () {
      final apex = Motion.cheerCrouch + Motion.cheerAir * 0.5;
      final pose = cheerPose(rest, apex);
      expect(pose.lift, closeTo(72, 0.5));
      expect(pose.armLeft, greaterThan(math.pi / 2));
      expect(pose.armRight, greaterThan(math.pi / 2));
      expect(pose.eyes, EyeShape.happy);
      expect(pose.mouth, MouthShape.wide);
    });

    test('squashes on landing, then springs past rest', () {
      final landing = Motion.cheerCrouch + Motion.cheerAir;
      final squash = [for (var ms = 0; ms < 400; ms += 5) cheerPose(rest, landing + _ms(ms)).scaleY];
      expect(squash.reduce(math.min), lessThan(0.9));
      expect(squash.reduce(math.max), greaterThan(1.02));
    });

    test('ends back at idle', () {
      final idle = idlePose(_ms(2500), BlinkSchedule(1));
      _expectSamePose(cheerPose(idle, Motion.cheerTotal + _ms(400)), idle);
    });
  });

  group('react', () {
    final idle = idlePose(_ms(1800), BlinkSchedule(1));

    test('happy holds a smiling face, then lets go', () {
      final hold = happyPose(idle, Motion.happyIn + Motion.reactHold * 0.5);
      expect(hold.eyes, EyeShape.happy);
      expect(hold.mouth, MouthShape.wide);
      expect(hold.browRaise, greaterThan(4));
      final done = Motion.happyIn + Motion.reactHold + Motion.reactOut;
      _expectSamePose(happyPose(idle, done + _ms(100)), idle);
    });

    test('sad droops: frown, brows up in the middle, head down', () {
      final hold = sadPose(idle, Motion.sadIn + _ms(100));
      expect(hold.mouth, MouthShape.frown);
      expect(hold.browTilt, greaterThan(0.3));
      expect(hold.headShift.dy, greaterThan(idle.headShift.dy + 6));
      expect(hold.scaleY, lessThan(idle.scaleY));
      final done = Motion.sadIn + Motion.reactHold + Motion.reactOut;
      _expectSamePose(sadPose(idle, done + _ms(100)), idle);
    });
  });

  test('reduced motion maps every action to a still pose', () {
    expect(stillPose(CharacterAction.idle), CharacterPose.rest);
    expect(stillPose(CharacterAction.talk), CharacterPose.rest);
    expect(stillPose(CharacterAction.cheer).eyes, EyeShape.happy);
    expect(stillPose(CharacterAction.cheer).lift, 0);
    expect(stillPose(CharacterAction.happy).mouth, MouthShape.wide);
    expect(stillPose(CharacterAction.sad).mouth, MouthShape.frown);
  });

  test('pose blending hits both ends and switches shapes halfway', () {
    const a = CharacterPose.rest;
    final b = happyFace(CharacterPose.rest).copyWith(lift: 10);
    expect(CharacterPose.lerp(a, b, 0), a);
    expect(CharacterPose.lerp(a, b, 1), b);
    expect(CharacterPose.lerp(a, b, 0.49).mouth, MouthShape.closed);
    expect(CharacterPose.lerp(a, b, 0.5).mouth, MouthShape.wide);
  });
}
