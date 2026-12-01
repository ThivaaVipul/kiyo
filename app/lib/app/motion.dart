import 'package:flutter/animation.dart';

/// Kiyo's closed set of named motions: every timing and curve lives here, so
/// motion stays consistent and is tuned in one place. Widgets use these, never
/// their own timings.
abstract final class Motion {
  /// Cross-fade when a new action interrupts the current one.
  static const blend = Duration(milliseconds: 160);
  static const Curve blendCurve = Curves.easeOutCubic;

  // Idle: breathing and blinking.
  static const breathPeriod = Duration(milliseconds: 3400);
  static const blink = Duration(milliseconds: 150);
  static const firstBlink = Duration(milliseconds: 700);
  static const blinkGapMin = Duration(milliseconds: 2200);
  static const blinkGapMax = Duration(milliseconds: 4800);
  static const doubleBlinkGap = Duration(milliseconds: 260);
  static const doubleBlinkChance = 0.25;

  // Talk: the mouth follows the clip's mouth track, the head sways and nods.
  static const talkSwayPeriod = Duration(milliseconds: 1700);
  // Mouths read in sync when they lead the sound slightly; tune on a phone,
  // where audio output latency pulls the other way.
  static const mouthLead = Duration(milliseconds: 33);
  static const talkEnergyWindow = Duration(milliseconds: 160);
  static const talkFade = Duration(milliseconds: 220);

  // Celebration (cheer): crouch, jump, land with a spring, arms up, confetti.
  static const cheerCrouch = Duration(milliseconds: 180);
  static const cheerAir = Duration(milliseconds: 520);
  static const cheerArmsUp = Duration(milliseconds: 220);
  static const cheerArmsDownAt = Duration(milliseconds: 1150);
  static const cheerWave = Duration(milliseconds: 340);
  static const cheerFaceIn = Duration(milliseconds: 120);
  static const cheerFaceOut = Duration(milliseconds: 160);
  static const cheerFaceUntil = Duration(milliseconds: 1350);

  /// By now the cheer has settled back to idle; flows can wait on this.
  static const cheerTotal = Duration(milliseconds: 1700);
  static const Curve cheerCrouchCurve = Curves.easeOutCubic;
  static const Curve armsUpCurve = Curves.easeOutBack;
  static const landingSpring = SpringDescription(mass: 1, stiffness: 520, damping: 13);
  static const armsDropSpring = SpringDescription(mass: 1, stiffness: 200, damping: 19);

  // React: happy pops in, sad droops in; both hold, then let go.
  static const happyIn = Duration(milliseconds: 260);
  static const sadIn = Duration(milliseconds: 480);
  static const reactHold = Duration(milliseconds: 1500);
  static const reactOut = Duration(milliseconds: 360);
  static const giggle = Duration(milliseconds: 190);
  static const happyWobblePeriod = Duration(milliseconds: 1100);
  static const sighAt = Duration(milliseconds: 900);
  static const sigh = Duration(milliseconds: 700);
  static const Curve happyInCurve = Curves.easeOutBack;
  static const Curve sadInCurve = Curves.easeInOutCubic;
  static const Curve reactOutCurve = Curves.easeInOutCubic;
  static const hopSpring = SpringDescription(mass: 1, stiffness: 700, damping: 16);

  // Celebration burst: fires at take-off, then falls and fades.
  static const burstDelay = cheerCrouch;
  static const burstLife = Duration(milliseconds: 2100);
  static const sparkleLife = Duration(milliseconds: 480);
}
