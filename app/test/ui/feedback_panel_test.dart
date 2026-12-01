import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/app/motion.dart';
import 'package:kiyo/ui/feedback_panel.dart';
import 'package:kiyo/ui/kiyo_button.dart';
import 'package:kiyo/ui/mark_badge.dart';

import 'ui_harness.dart';

void main() {
  setUpAll(loadFonts);

  Widget panel({required bool right, VoidCallback? onContinue, String? line}) => FeedbackPanel(
    right: right,
    title: right ? Ta.right : Ta.wrong,
    line: line,
    continueLabel: Ta.continueLabel,
    onContinue: onContinue ?? () {},
  );

  Future<void> show(WidgetTester tester, Widget child, {bool still = false, double textScale = 1}) => showKit(
    tester,
    child,
    still: still,
    textScale: textScale,
    padding: EdgeInsets.zero,
    alignment: Alignment.bottomCenter,
  );

  testWidgets('right: the title, the line and a teal continue', (tester) async {
    await show(tester, panel(right: true, line: Ta.helloLine));
    await tester.pumpAndSettle();
    expect(find.text(Ta.right), findsOneWidget);
    expect(find.text(Ta.helloLine), findsOneWidget);
    expect(tester.widget<KiyoButton>(find.byType(KiyoButton)).tone, KiyoButtonTone.teal);
    expect(tester.widget<MarkBadge>(find.byType(MarkBadge)).right, isTrue);
  });

  testWidgets('wrong: a coral continue and a cross', (tester) async {
    await show(tester, panel(right: false));
    await tester.pumpAndSettle();
    expect(find.text(Ta.wrong), findsOneWidget);
    expect(tester.widget<KiyoButton>(find.byType(KiyoButton)).tone, KiyoButtonTone.coral);
    expect(tester.widget<MarkBadge>(find.byType(MarkBadge)).right, isFalse);
  });

  testWidgets('rises from below after its delay, and takes no tap until it is up', (tester) async {
    var taps = 0;
    await show(tester, panel(right: true, onContinue: () => taps++));
    await tester.pump();
    final screen = tester.getSize(find.byType(Scaffold)).height;
    expect(tester.getTopLeft(find.byType(KiyoButton)).dy, greaterThanOrEqualTo(screen), reason: 'waits below');

    await tester.pump(Motion.panelDelay + Motion.panelRise * 0.5);
    expect(tester.getTopLeft(find.byType(KiyoButton)).dy, lessThan(screen), reason: 'rising');
    await tester.tap(find.byType(KiyoButton), warnIfMissed: false);
    await tester.pump();
    expect(taps, 0, reason: 'a second tap meant for the answer');

    await tester.pumpAndSettle();
    await tester.tap(find.byType(KiyoButton));
    await tester.pumpAndSettle();
    expect(taps, 1);
  });

  testWidgets('TalkBack hears the verdict as it appears', (tester) async {
    final semantics = tester.ensureSemantics();
    await show(tester, panel(right: true, line: Ta.helloLine));
    await tester.pumpAndSettle();
    expect(tester.getSemantics(find.text(Ta.right)), isSemantics(isLiveRegion: true));
    semantics.dispose();
  });

  testWidgets('reduced motion: in place and tappable at once', (tester) async {
    var taps = 0;
    await show(tester, panel(right: true, onContinue: () => taps++), still: true);
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
    final screen = tester.getSize(find.byType(Scaffold)).height;
    expect(tester.getBottomLeft(find.byType(KiyoButton)).dy, lessThan(screen));
    await tester.tap(find.byType(KiyoButton));
    await tester.pump();
    expect(taps, 1);
  });

  for (final right in [true, false]) {
    testWidgets('Tamil at text scale 2 fits (${right ? 'right' : 'wrong'})', (tester) async {
      await show(tester, panel(right: right, line: '${Ta.rightAnswer}: ${Ta.howAreYou}'), textScale: 2);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(lineCount(tester, find.text(right ? Ta.right : Ta.wrong)), 1);
    });
  }
}
