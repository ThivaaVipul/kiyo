import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/app/motion.dart';
import 'package:kiyo/ui/answer_choice.dart';
import 'package:kiyo/ui/glyphs.dart';
import 'package:kiyo/ui/mark_badge.dart';

import 'ui_harness.dart';

void main() {
  setUpAll(loadFonts);

  Widget choice(AnswerState state, {VoidCallback? onTap}) => SizedBox(
    width: 160,
    child: AnswerChoice(label: Ta.hello, state: state, onTap: onTap),
  );

  Rect label(WidgetTester tester) => tester.getRect(find.text(Ta.hello));

  SparklesPainter? sparkles(WidgetTester tester) {
    final paints = tester.widgetList<CustomPaint>(
      find.descendant(of: find.byType(AnswerChoice), matching: find.byType(CustomPaint)),
    );
    return paints.map((p) => p.foregroundPainter).whereType<SparklesPainter>().firstOrNull;
  }

  testWidgets('reports a tap while open, none once answered', (tester) async {
    var taps = 0;
    await showKit(tester, choice(AnswerState.idle, onTap: () => taps++));
    await tester.tap(find.byType(AnswerChoice));
    await tester.pumpAndSettle();
    expect(taps, 1);

    await showKit(tester, choice(AnswerState.right));
    await tester.tap(find.byType(AnswerChoice));
    await tester.pumpAndSettle();
    expect(taps, 1);
  });

  testWidgets('selected: no mark yet, and TalkBack hears it is selected', (tester) async {
    final semantics = tester.ensureSemantics();
    await showKit(tester, choice(AnswerState.selected, onTap: () {}));
    expect(find.byType(MarkBadge), findsNothing);
    expect(tester.getSemantics(find.byType(AnswerChoice)), isSemantics(isSelected: true, isButton: true));
    semantics.dispose();
  });

  testWidgets('right: pops, draws the tick with sparkles, then settles', (tester) async {
    await showKit(tester, choice(AnswerState.idle));
    final rest = label(tester);
    await showKit(tester, choice(AnswerState.right));
    await tester.pump();

    await tester.pump(const Duration(milliseconds: 90));
    expect(label(tester).width, greaterThan(rest.width * 1.02), reason: 'mid pop');
    expect(find.byType(MarkBadge), findsOneWidget);

    await tester.pump(Motion.rightSparkleDelay + const Duration(milliseconds: 100) - const Duration(milliseconds: 90));
    final mid = sparkles(tester)!.progress;
    expect(mid, inExclusiveRange(0, 1), reason: 'sparkles in the air');
    expect(tester.widget<MarkBadge>(find.byType(MarkBadge)).drawn, inExclusiveRange(0, 1), reason: 'tick drawing');

    await tester.pumpAndSettle();
    expect(label(tester), rest);
    expect(tester.widget<MarkBadge>(find.byType(MarkBadge)).drawn, 1);
    expect(sparkles(tester)!.progress, 1, reason: 'sparkles gone');
  });

  testWidgets('wrong: shakes, shows a cross, then rests where it was', (tester) async {
    await showKit(tester, choice(AnswerState.idle));
    final rest = label(tester);
    await showKit(tester, choice(AnswerState.wrong));
    await tester.pump();
    var furthest = 0.0;
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      final off = (label(tester).center.dx - rest.center.dx).abs();
      if (off > furthest) furthest = off;
    }
    expect(furthest, greaterThan(4), reason: 'a visible shake');
    expect(furthest, lessThan(9), reason: 'a short one');
    await tester.pumpAndSettle();
    expect(label(tester), rest);
    expect(tester.widget<MarkBadge>(find.byType(MarkBadge)).right, isFalse);
  });

  testWidgets('a calm reveal tints and ticks without the pop or sparkles', (tester) async {
    await showKit(tester, choice(AnswerState.idle));
    final rest = label(tester);
    await showKit(
      tester,
      SizedBox(
        width: 160,
        child: AnswerChoice(label: Ta.hello, state: AnswerState.right, celebrate: false),
      ),
    );
    await tester.pump();
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(label(tester), rest);
      expect(sparkles(tester)!.progress, 0);
    }
    await tester.pumpAndSettle();
    expect(tester.widget<MarkBadge>(find.byType(MarkBadge)).drawn, 1);
  });

  testWidgets('built straight into a verdict shows it still', (tester) async {
    await showKit(tester, choice(AnswerState.right));
    expect(tester.hasRunningAnimations, isFalse);
    expect(tester.widget<MarkBadge>(find.byType(MarkBadge)).drawn, 1);
  });

  testWidgets('reduced motion: the new state shows at once, no pop, shake or sparkles', (tester) async {
    await showKit(tester, choice(AnswerState.idle), still: true);
    final rest = label(tester);
    for (final state in [AnswerState.right, AnswerState.wrong]) {
      await showKit(tester, choice(state), still: true);
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
      expect(label(tester), rest);
      expect(tester.widget<MarkBadge>(find.byType(MarkBadge)).drawn, 1);
    }
  });

  testWidgets('Tamil at text scale 2 in two columns: fits and never splits a word', (tester) async {
    const labels = [Ta.thanks, Ta.sorry, Ta.hello, Ta.okay];
    await showKit(
      tester,
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final row in [labels.sublist(0, 2), labels.sublist(2)])
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Row(
                children: [
                  Expanded(
                    child: AnswerChoice(label: row[0], state: AnswerState.right),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AnswerChoice(label: row[1], state: AnswerState.wrong),
                  ),
                ],
              ),
            ),
        ],
      ),
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
    for (final word in labels) {
      expect(lineCount(tester, find.text(word)), 1, reason: word);
    }
  });
}
