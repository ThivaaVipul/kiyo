import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/ui/streak_flame.dart';

import 'ui_harness.dart';

void main() {
  setUpAll(loadFonts);

  Widget flame(int count, {int? from, bool lit = true}) =>
      StreakFlame(count: count, from: from, lit: lit, label: Ta.days);

  // The word after the number in Ta.days, which stays still while the number rolls.
  final word = Ta.days(1).substring(1);

  testWidgets('shows its count in the caller\'s words, read out as one label', (tester) async {
    final semantics = tester.ensureSemantics();
    await showKit(tester, flame(3));
    expect(find.text(Ta.days(3)), findsOneWidget);
    expect(tester.getSemantics(find.byType(StreakFlame)), isSemantics(label: Ta.days(3)));
    semantics.dispose();
  });

  testWidgets('counting up rolls only the number, then settles on the new count', (tester) async {
    await showKit(tester, flame(3));
    await showKit(tester, flame(4));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('3'), findsOneWidget, reason: 'the old number rolling out');
    expect(find.text('4'), findsOneWidget, reason: 'the new number rolling in');
    expect(find.text(word), findsOneWidget, reason: 'the words stay put');
    await tester.pumpAndSettle();
    expect(find.text(Ta.days(4)), findsOneWidget);
    expect(find.text('3'), findsNothing);
  });

  testWidgets('on first show, counts up from yesterday\'s streak', (tester) async {
    await showKit(tester, flame(5, from: 4));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('4'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text(Ta.days(5)), findsOneWidget);
  });

  testWidgets('a streak that drops to zero just changes, unlit', (tester) async {
    await showKit(tester, flame(4));
    await showKit(tester, flame(0, lit: false));
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
    expect(find.text(Ta.days(0)), findsOneWidget);
  });

  testWidgets('reduced motion: the new count shows at once', (tester) async {
    await showKit(tester, flame(3), still: true);
    await showKit(tester, flame(4), still: true);
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
    expect(find.text(Ta.days(4)), findsOneWidget);
  });

  testWidgets('Tamil at text scale 2 fits', (tester) async {
    await showKit(tester, flame(12), textScale: 2);
    await showKit(tester, flame(13), textScale: 2);
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(tester.takeException(), isNull);
  });

  group('splitChange', () {
    test('keeps the shared words and splits out the number', () {
      expect(splitChange('3 days', '4 days'), ('', '3', '4', ' days'));
      expect(splitChange('9 days', '10 days'), ('', '9', '10', ' days'));
      expect(splitChange('day 3 of 7', 'day 4 of 7'), ('day ', '3', '4', ' of 7'));
    });

    test('never cuts inside a word', () {
      expect(splitChange('12', '13'), ('', '12', '13', ''));
      expect(splitChange('ab3', 'ab4'), ('', 'ab3', 'ab4', ''));
      expect(splitChange('1 day', '2 days'), ('', '1 day', '2 days', ''));
    });
  });
}
