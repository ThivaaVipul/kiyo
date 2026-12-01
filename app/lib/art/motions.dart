import 'dart:math' as math;

import 'package:flutter/animation.dart';
import 'package:flutter/physics.dart';

import 'package:kiyo/app/motion.dart';
import 'package:kiyo/art/mouth_track.dart';
import 'package:kiyo/art/pose.dart';

enum CharacterAction { idle, talk, cheer, happy, sad }

// Amplitudes in artboard units and radians, sized for the shared artboard.
const _breath = 0.014;
const _crouchDepth = 0.10;
const _jumpHeight = 72.0;
const _landingImpact = 4.0;
const _armsUp = 2.2;
const _hopHeight = 14.0;
const _giggleHeight = 6.0;

/// Seeded blink times, so idle looks random but every run renders the same.
class BlinkSchedule {
  BlinkSchedule(int seed) : _random = math.Random(seed);

  final math.Random _random;
  final _starts = <int>[];
  var _lastWasPair = false;

  /// How shut the eyes are at [t]: 0 open, 1 closed.
  double closureAt(Duration t) {
    final us = t.inMicroseconds;
    while (_starts.isEmpty || _starts.last <= us) {
      _starts.add(_nextStart());
    }
    var lo = 0;
    var hi = _starts.length;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (_starts[mid] <= us) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    if (lo == 0) return 0;
    final u = (us - _starts[lo - 1]) / Motion.blink.inMicroseconds;
    return u >= 1 ? 0 : _lid(u);
  }

  int _nextStart() {
    if (_starts.isEmpty) return Motion.firstBlink.inMicroseconds;
    if (!_lastWasPair && _random.nextDouble() < Motion.doubleBlinkChance) {
      _lastWasPair = true;
      return _starts.last + Motion.doubleBlinkGap.inMicroseconds;
    }
    _lastWasPair = false;
    final min = Motion.blinkGapMin.inMicroseconds;
    final spread = Motion.blinkGapMax.inMicroseconds - min;
    return _starts.last + min + _random.nextInt(spread);
  }

  // Lids drop fast, rest shut a moment, then lift a little slower.
  static double _lid(double u) {
    if (u < 0.3) return Curves.easeIn.transform(u / 0.3);
    if (u < 0.55) return 1;
    return 1 - Curves.easeOut.transform((u - 0.55) / 0.45);
  }
}

/// Breathing and blinking; every other motion is layered on top of this.
CharacterPose idlePose(Duration clock, BlinkSchedule blinks) {
  final phase = 2 * math.pi * _ratio(clock, Motion.breathPeriod);
  final breath = math.sin(phase);
  // Head and arms trail the chest a little, so the body reads as soft.
  final trail = math.sin(phase - 0.9);
  return CharacterPose(
    scaleY: 1 + _breath * breath,
    scaleX: 1 - _breath * 0.35 * breath,
    headShift: Offset(0, -1.4 * trail),
    headTilt: 0.02 * math.sin(phase * 0.5 + 0.6),
    armLeft: 0.018 * trail,
    armRight: 0.018 * trail,
    eyeOpen: 1 - blinks.closureAt(clock),
  );
}

/// The mouth follows [track] at the playback [position]; the head nods with
/// the voice's energy and sways while the clip plays.
CharacterPose talkPose(CharacterPose idle, {required MouthTrack track, required Duration position}) {
  final fadeIn = _ramp(position, Duration.zero, Motion.talkFade);
  final fadeOut = 1 - _ramp(position, track.duration, Motion.talkFade);
  final activity = math.min(fadeIn, fadeOut);
  final energy = track.energyAt(position, Motion.talkEnergyWindow);
  final sway = math.sin(2 * math.pi * _ratio(position, Motion.talkSwayPeriod));
  return idle.copyWith(
    mouth: MouthShape.values[track.shapeAt(position + Motion.mouthLead)],
    headTilt: idle.headTilt + 0.035 * sway * activity,
    headShift: idle.headShift + Offset(0, 4 * energy),
    faceShift: Offset(0, 2.2 * energy),
    browRaise: 2.5 * energy,
  );
}

/// Crouch, jump with arms up, land on a spring, wave, settle.
CharacterPose cheerPose(CharacterPose idle, Duration t) {
  const takeoff = Motion.cheerCrouch;
  final landing = Motion.cheerCrouch + Motion.cheerAir;

  var lift = 0.0;
  double squash;
  if (t < takeoff) {
    squash = -_crouchDepth * Motion.cheerCrouchCurve.transform(_ramp(t, Duration.zero, takeoff));
  } else if (t < landing) {
    final u = _ramp(t, takeoff, Motion.cheerAir);
    lift = _jumpHeight * 4 * u * (1 - u);
    squash = _airStretch.transform(u);
  } else {
    squash = _landing.x(_seconds(t - landing));
  }

  final crouch = _ramp(t, Duration.zero, takeoff);
  final armsUp = _ramp(t, takeoff, Motion.cheerArmsUp);
  // Arms drop on a spring: a quick fall, a small swing past rest, settle.
  final held = t < Motion.cheerArmsDownAt ? 1.0 : _armsDrop.x(_seconds(t - Motion.cheerArmsDownAt));
  final up = Motion.armsUpCurve.transform(armsUp) * held;
  final tuck = -0.12 * Curves.easeOut.transform(crouch) * (1 - armsUp);
  double arm(double phase) {
    final wave =
        0.09 * math.sin(2 * math.pi * (_ratio(t - takeoff, Motion.cheerWave) + phase)) * armsUp * held.clamp(0.0, 1.0);
    return _armsUp * up + wave + tuck;
  }

  final faceIn = _ramp(t, takeoff, Motion.cheerFaceIn);
  final faceOut = _ramp(t, Motion.cheerFaceUntil - Motion.cheerFaceOut, Motion.cheerFaceOut);
  final excited = t >= takeoff && t < Motion.cheerFaceUntil;
  final air = t >= takeoff && t < landing ? _ramp(t, takeoff, Motion.cheerAir) : 0.0;

  return idle.copyWith(
    lift: lift,
    scaleY: idle.scaleY + squash,
    scaleX: idle.scaleX - squash * 0.6,
    headShift: idle.headShift + Offset(0, 4 * Curves.easeOut.transform(crouch) * (1 - armsUp)),
    headTilt: idle.headTilt + 0.07 * math.sin(math.pi * air),
    armLeft: idle.armLeft + arm(0),
    armRight: idle.armRight + arm(0.2),
    eyes: excited ? EyeShape.happy : idle.eyes,
    mouth: excited ? MouthShape.wide : idle.mouth,
    browRaise: 7 * faceIn * (1 - faceOut) - 2 * crouch * (1 - armsUp),
  );
}

/// A quick hop with a happy face, held, then released.
CharacterPose happyPose(CharacterPose idle, Duration t) {
  final w = _reactWeight(t, Motion.happyIn, Motion.happyInCurve);
  final pose = CharacterPose.lerp(idle, happyFace(idle), w);
  final hopU = _ramp(t, Duration.zero, Motion.happyIn);
  var lift = hopU < 1 ? _hopHeight * math.sin(math.pi * hopU) : 0.0;
  final settle = hopU < 1 ? 0.04 * math.sin(math.pi * hopU) : _hop.x(_seconds(t - Motion.happyIn));
  // Two giggle hops after the pop, the second smaller.
  final g = _ratio(t - Motion.happyIn, Motion.giggle);
  if (g >= 0 && g < 2) {
    final n = g.floor();
    lift += _giggleHeight * math.pow(0.55, n) * math.sin(math.pi * (g - n));
  }
  final wobble = 0.035 * math.sin(2 * math.pi * _ratio(t, Motion.happyWobblePeriod)) * w.clamp(0.0, 1.0);
  return pose.copyWith(
    lift: pose.lift + lift,
    scaleY: pose.scaleY + settle,
    scaleX: pose.scaleX - settle * 0.6,
    headTilt: pose.headTilt + wobble,
  );
}

/// Droops into a sad face, sighs once, then recovers.
CharacterPose sadPose(CharacterPose idle, Duration t) {
  final w = _reactWeight(t, Motion.sadIn, Motion.sadInCurve);
  final pose = CharacterPose.lerp(idle, sadFace(idle), w);
  final s = _ramp(t, Motion.sighAt, Motion.sigh);
  final sigh = s > 0 && s < 1 ? math.sin(2 * math.pi * s) : 0.0;
  return pose.copyWith(scaleY: pose.scaleY + 0.016 * sigh * w, headShift: pose.headShift + Offset(0, -2.5 * sigh * w));
}

CharacterPose happyFace(CharacterPose base) => base.copyWith(
  eyes: EyeShape.happy,
  mouth: MouthShape.wide,
  browRaise: base.browRaise + 6,
  headTilt: base.headTilt + 0.08,
  armLeft: base.armLeft + 0.22,
  armRight: base.armRight + 0.22,
);

CharacterPose sadFace(CharacterPose base) => base.copyWith(
  mouth: MouthShape.frown,
  mouthScale: 1.1,
  browTilt: 0.38,
  browRaise: base.browRaise - 1.5,
  eyeOpen: base.eyeOpen * 0.82,
  gaze: const Offset(0, 2.5),
  headShift: base.headShift + const Offset(0, 9),
  faceShift: const Offset(0, 4),
  headTilt: base.headTilt - 0.08,
  scaleY: base.scaleY - 0.035,
  scaleX: base.scaleX + 0.012,
  armLeft: base.armLeft - 0.1,
  armRight: base.armRight - 0.1,
);

/// Reduced motion: a calm, still version of each action.
CharacterPose stillPose(CharacterAction action) => switch (action) {
  CharacterAction.idle || CharacterAction.talk => CharacterPose.rest,
  CharacterAction.cheer || CharacterAction.happy => happyFace(CharacterPose.rest),
  CharacterAction.sad => sadFace(CharacterPose.rest),
};

/// The action's pose at [since] its start, layered over [idle].
CharacterPose actionPose(
  CharacterAction action,
  CharacterPose idle, {
  required Duration since,
  MouthTrack? track,
  Duration? talkPosition,
}) {
  return switch (action) {
    CharacterAction.idle => idle,
    CharacterAction.talk when track != null => talkPose(idle, track: track, position: talkPosition ?? since),
    CharacterAction.talk => idle,
    CharacterAction.cheer => cheerPose(idle, since),
    CharacterAction.happy => happyPose(idle, since),
    CharacterAction.sad => sadPose(idle, since),
  };
}

// Stretch through the jump: out of the crouch into a stretch, round at the
// top, a slight stretch again just before touching down.
final _airStretch = TweenSequence<double>([
  TweenSequenceItem(
    tween: Tween(begin: -_crouchDepth, end: 0.10).chain(CurveTween(curve: Curves.easeOut)),
    weight: 12,
  ),
  TweenSequenceItem(tween: Tween(begin: 0.10, end: 0.0).chain(CurveTween(curve: Curves.easeInOut)), weight: 38),
  TweenSequenceItem(tween: Tween(begin: 0.0, end: 0.04).chain(CurveTween(curve: Curves.easeIn)), weight: 42),
  TweenSequenceItem(tween: Tween(begin: 0.04, end: 0.0), weight: 8),
]);

// Squash on touchdown that springs back past rest and settles.
final _landing = SpringSimulation(Motion.landingSpring, 0, 0, -_landingImpact);
final _hop = SpringSimulation(Motion.hopSpring, 0, 0, -1.6);
final _armsDrop = SpringSimulation(Motion.armsDropSpring, 1, 0, 0);

double _reactWeight(Duration t, Duration inTime, Curve inCurve) {
  final outAt = inTime + Motion.reactHold;
  if (t < inTime) return inCurve.transform(_ramp(t, Duration.zero, inTime));
  if (t < outAt) return 1;
  return 1 - Motion.reactOutCurve.transform(_ramp(t, outAt, Motion.reactOut));
}

double _seconds(Duration d) => d.inMicroseconds / Duration.microsecondsPerSecond;

double _ratio(Duration t, Duration period) => t.inMicroseconds / period.inMicroseconds;

/// 0 before [start], 1 after [start] + [length], linear in between.
double _ramp(Duration t, Duration start, Duration length) =>
    ((t - start).inMicroseconds / length.inMicroseconds).clamp(0.0, 1.0);
