import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/app/motion.dart';
import 'package:kiyo/ui/celebration_burst.dart';

import 'ui_harness.dart';

void main() {
  setUpAll(loadFonts);

  Finder pieces() => find.descendant(of: find.byType(CelebrationBurst), matching: find.byType(CustomPaint));

  Widget burst({int cue = 0, VoidCallback? onTap}) => Stack(
    fit: StackFit.expand,
    children: [
      Center(
        child: ElevatedButton(onPressed: onTap, child: const Text('ok')),
      ),
      CelebrationBurst(cue: cue),
    ],
  );

  testWidgets('fires when it appears and clears once the pieces are gone', (tester) async {
    await showKit(tester, burst());
    await tester.pump(const Duration(milliseconds: 300));
    expect(pieces(), findsOneWidget);
    await tester.pump(Motion.burstLife + const Duration(milliseconds: 200));
    await tester.pump();
    expect(pieces(), findsNothing);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('a new cue fires again', (tester) async {
    await showKit(tester, burst());
    await tester.pumpAndSettle();
    expect(pieces(), findsNothing);
    await showKit(tester, burst(cue: 1));
    await tester.pump(const Duration(milliseconds: 100));
    expect(pieces(), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('never takes a tap meant for what is under it', (tester) async {
    var taps = 0;
    await showKit(tester, burst(onTap: () => taps++));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('ok'));
    expect(taps, 1);
    await tester.pumpAndSettle();
  });

  testWidgets('reduced motion: no confetti at all', (tester) async {
    await showKit(tester, burst(), still: true);
    await tester.pump(const Duration(milliseconds: 300));
    expect(pieces(), findsNothing);
    expect(tester.hasRunningAnimations, isFalse);
  });
}
