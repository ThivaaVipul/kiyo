import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/ui/ledge.dart';

import 'ui_harness.dart';

void main() {
  setUpAll(loadFonts);

  const face = ValueKey('face');
  const depth = 6.0;

  Widget ledge({VoidCallback? onTap}) => Ledge(
    depth: depth,
    onTap: onTap,
    child: const SizedBox(key: face, width: 160, height: 48),
  );

  double top(WidgetTester tester) => tester.getTopLeft(find.byKey(face)).dy;

  testWidgets('a press sinks the face onto its ledge, and letting go springs it a little past rest', (tester) async {
    var taps = 0;
    await showKit(tester, ledge(onTap: () => taps++));
    final rest = top(tester);

    final finger = await tester.startGesture(tester.getCenter(find.byKey(face)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(top(tester), closeTo(rest + depth, 0.01));

    await finger.up();
    var highest = rest + depth;
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      if (top(tester) < highest) highest = top(tester);
    }
    expect(highest, lessThan(rest - depth * 0.1), reason: 'springs back past rest');
    expect(highest, greaterThan(rest - depth * 0.36), reason: 'but only a little');
    await tester.pumpAndSettle();
    expect(top(tester), closeTo(rest, 0.01));
    expect(taps, 1);
  });

  testWidgets('a quick tap still shows the whole press', (tester) async {
    await showKit(tester, ledge(onTap: () {}));
    final rest = top(tester);
    await tester.tap(find.byKey(face));
    var lowest = rest;
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      if (top(tester) > lowest) lowest = top(tester);
    }
    expect(lowest, closeTo(rest + depth, 0.5));
    await tester.pumpAndSettle();
  });

  testWidgets('with reduced motion the face just goes down and up, never past rest', (tester) async {
    await showKit(tester, ledge(onTap: () {}), still: true);
    final rest = top(tester);
    final finger = await tester.startGesture(tester.getCenter(find.byKey(face)));
    await tester.pump();
    expect(top(tester), closeTo(rest + depth, 0.01));
    await finger.up();
    await tester.pump();
    expect(top(tester), closeTo(rest, 0.01));
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('without onTap it stays put', (tester) async {
    await showKit(tester, ledge());
    final rest = top(tester);
    final finger = await tester.startGesture(tester.getCenter(find.byKey(face)));
    await tester.pump(const Duration(milliseconds: 100));
    expect(top(tester), rest);
    await finger.up();
  });
}
