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

  // The UI motions (lib/ui) start here. Amplitudes stay with each widget.

  // Press: the face sinks onto its ledge, then springs back slightly past rest.
  static const pressDown = Duration(milliseconds: 70);
  static const Curve pressDownCurve = Curves.easeOut;
  static const pressSpring = SpringDescription(mass: 1, stiffness: 820, damping: 21);

  // Right: the answer tints and pops, a tick draws in, sparkles fly off it.
  static const rightTint = Duration(milliseconds: 160);
  static const Curve rightTintCurve = Curves.easeOut;
  static const rightPop = Duration(milliseconds: 420);
  static const rightTickDelay = Duration(milliseconds: 60);
  static const rightTick = Duration(milliseconds: 380);
  static const Curve rightTickCurve = Curves.easeOutBack;
  static const rightTickDrawAt = Duration(milliseconds: 170);
  static const rightTickDraw = Duration(milliseconds: 270);
  static const Curve rightTickDrawCurve = Curves.easeOut;
  static const rightSparkleDelay = Duration(milliseconds: 170);
  static const rightSparkle = Duration(milliseconds: 620);

  // Wrong: a short shake and a soft tint.
  static const wrongTint = Duration(milliseconds: 220);
  static const Curve wrongTintCurve = Curves.easeOut;
  static const wrongShake = Duration(milliseconds: 400);

  /// By now every right and wrong beat has settled.
  static const answerTotal = Duration(milliseconds: 800);

  // Feedback panel: rises a beat after the answer; its badge and title pop
  // in as it lands.
  static const panelDelay = Duration(milliseconds: 220);
  static const panelRise = Duration(milliseconds: 460);
  static const Curve panelRiseCurve = Curves.easeOutBack;
  static const panelBadgeDelay = Duration(milliseconds: 140);
  static const panelBadge = Duration(milliseconds: 360);

  // Progress: the bar fills after the pop, then a shine runs along the fill.
  static const progressDelay = Duration(milliseconds: 380);
  static const progressFill = Duration(milliseconds: 620);
  static const Curve progressFillCurve = Curves.easeOutCubic;
  static const progressShineDelay = Duration(milliseconds: 240);
  static const progressShine = Duration(milliseconds: 560);
  static const Curve progressShineCurve = Curves.easeInOut;

  // Streak: the flame flares on a spring and the count rolls up.
  static const streakFlare = Duration(milliseconds: 140);
  static const Curve streakFlareCurve = Curves.easeOut;
  static const streakFlareSpring = SpringDescription(mass: 1, stiffness: 320, damping: 10);
  static const streakRollDelay = Duration(milliseconds: 80);
  static const streakRoll = Duration(milliseconds: 460);
  static const Curve streakRollCurve = Curves.easeOutBack;
  static const streakSparkle = Duration(milliseconds: 640);
  static const streakTotal = Duration(milliseconds: 1100);

  // Unlock: the shackle pops, the lock flies off, the node crouches, jumps
  // into its new colour and size, and lands on a spring; the glow and the
  // sparkles come with the landing.
  static const unlockShackle = Duration(milliseconds: 200);
  static const Curve unlockShackleCurve = Curves.easeOutBack;
  static const unlockLockOutAt = Duration(milliseconds: 160);
  static const unlockLockOut = Duration(milliseconds: 300);
  static const Curve unlockLockOutCurve = Curves.easeIn;
  static const unlockCrouchAt = Duration(milliseconds: 140);
  static const unlockCrouch = Duration(milliseconds: 190);
  static const Curve unlockCrouchCurve = Curves.easeOut;
  static const unlockJump = Duration(milliseconds: 320);
  static const Curve unlockGrowCurve = Curves.easeOutBack;
  static const unlockTint = Duration(milliseconds: 200);
  static const Curve unlockTintCurve = Curves.easeInOut;
  static const unlockIconAt = Duration(milliseconds: 490);
  static const unlockIcon = Duration(milliseconds: 380);
  static const Curve unlockIconCurve = Curves.easeOutBack;
  static const unlockLandingSpring = SpringDescription(mass: 1, stiffness: 520, damping: 13);
  static const unlockGlow = Duration(milliseconds: 420);
  static const Curve unlockGlowCurve = Curves.easeOutCubic;
  static const unlockSparkle = Duration(milliseconds: 620);
  static const unlockTotal = Duration(milliseconds: 1400);

  // Listen (Speak and check): while the microphone listens, a ring around it breathes and swells with the voice.
  static const listenBreath = Duration(milliseconds: 1400);
  static const listenFollow = Duration(milliseconds: 120);
  static const Curve listenCurve = Curves.easeOut;
}
