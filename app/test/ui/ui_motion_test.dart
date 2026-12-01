import 'package:flutter/physics.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/app/motion.dart';

double _seconds(Duration d) => d.inMicroseconds / Duration.microsecondsPerSecond;

/// The lowest point a spring released from [from] reaches, and when it has settled.
(double, double) _ride(SpringDescription spring, double from, double velocity) {
  final sim = SpringSimulation(spring, from, 0, velocity);
  var lowest = from;
  var settled = 0.0;
  for (var t = 0.0; t < 2; t += 0.001) {
    final x = sim.x(t);
    if (x < lowest) lowest = x;
    if (x.abs() > 0.01) settled = t;
  }
  return (lowest, settled);
}

void main() {
  test('the press springs back a little past rest and settles quickly', () {
    final (lowest, settled) = _ride(Motion.pressSpring, 1, 0);
    expect(lowest, inInclusiveRange(-0.35, -0.1));
    expect(settled, lessThan(0.6));
  });

  test('each motion clock outlasts its beats', () {
    expect(Motion.answerTotal, greaterThanOrEqualTo(Motion.rightSparkleDelay + Motion.rightSparkle));
    expect(Motion.answerTotal, greaterThanOrEqualTo(Motion.rightTickDelay + Motion.rightTick));
    expect(Motion.answerTotal, greaterThanOrEqualTo(Motion.rightTickDrawAt + Motion.rightTickDraw));
    expect(Motion.answerTotal, greaterThanOrEqualTo(Motion.wrongShake));
    expect(Motion.answerTotal, greaterThanOrEqualTo(Motion.rightPop));
    expect(Motion.streakTotal, greaterThanOrEqualTo(Motion.streakRollDelay + Motion.streakRoll));
    expect(Motion.streakTotal, greaterThanOrEqualTo(Motion.streakSparkle));

    final landAt = Motion.unlockCrouchAt + Motion.unlockCrouch + Motion.unlockJump;
    final (_, settled) = _ride(Motion.unlockLandingSpring, 0, -4);
    expect(_seconds(Motion.unlockTotal), greaterThan(_seconds(landAt) + settled));
    expect(Motion.unlockTotal, greaterThanOrEqualTo(landAt + Motion.unlockSparkle));
    expect(Motion.unlockTotal, greaterThanOrEqualTo(landAt + Motion.unlockGlow));
    expect(Motion.unlockTotal, greaterThanOrEqualTo(Motion.unlockIconAt + Motion.unlockIcon));
  });

  test('beats happen in order', () {
    expect(Motion.rightTickDrawAt, greaterThan(Motion.rightTickDelay), reason: 'the badge grows, then its tick draws');
    expect(Motion.progressDelay, greaterThan(Motion.panelDelay), reason: 'the pop, the panel, then the bar');
    expect(Motion.unlockLockOutAt, lessThan(Motion.unlockCrouchAt + Motion.unlockCrouch), reason: 'lock off first');
    expect(Motion.unlockIconAt, greaterThan(Motion.unlockCrouchAt + Motion.unlockCrouch), reason: 'icon mid-jump');
  });
}
