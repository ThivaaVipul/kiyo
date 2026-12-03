import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/app/motion.dart';
import 'package:kiyo/ui/course_node.dart';
import 'package:kiyo/ui/glyphs.dart';

import 'ui_harness.dart';

void main() {
  setUpAll(loadFonts);

  Iterable<T> painters<T>(WidgetTester tester) => tester
      .widgetList<CustomPaint>(find.descendant(of: find.byType(CourseNode), matching: find.byType(CustomPaint)))
      .map((p) => p.painter)
      .whereType<T>();

  testWidgets('every state takes the same space, so a path never shifts', (tester) async {
    for (final state in CourseNodeState.values) {
      await showKit(tester, CourseNode(state: state));
      expect(tester.getSize(find.byType(CourseNode)), CourseNode.boxFor(72));
    }
  });

  testWidgets('shows a tick when done, play when current, a lock when locked', (tester) async {
    await showKit(tester, const CourseNode(state: CourseNodeState.done));
    expect(painters<CheckPainter>(tester), hasLength(1));
    await showKit(tester, const CourseNode(state: CourseNodeState.current));
    await tester.pumpAndSettle();
    expect(painters<PlayPainter>(tester), hasLength(1));
    await showKit(tester, const CourseNode(state: CourseNodeState.locked));
    await tester.pumpAndSettle();
    expect(painters<LockPainter>(tester), hasLength(1));
  });

  testWidgets("a letter set's node shows its letter in place of play, and keeps the tick and the lock", (tester) async {
    const letter = 'a';
    final drawn = find.descendant(of: find.byType(CourseNode), matching: find.text(letter));
    await showKit(tester, const CourseNode(state: CourseNodeState.current, letter: letter));
    await tester.pumpAndSettle();
    expect(drawn, findsOneWidget);
    expect(painters<PlayPainter>(tester), isEmpty);
    await showKit(tester, const CourseNode(state: CourseNodeState.done, letter: letter));
    await tester.pumpAndSettle();
    expect(drawn, findsNothing);
    expect(painters<CheckPainter>(tester), hasLength(1));
    await showKit(tester, const CourseNode(state: CourseNodeState.locked, letter: letter));
    await tester.pumpAndSettle();
    expect(drawn, findsNothing);
    expect(painters<LockPainter>(tester), hasLength(1));

    // Unlocking, it lands open with the letter, which stays inside the node at any text size.
    await showKit(tester, const CourseNode(state: CourseNodeState.current, letter: letter), textScale: 3);
    await tester.pumpAndSettle();
    expect(drawn, findsOneWidget);
    expect(tester.getSize(find.byType(CourseNode)), CourseNode.boxFor(72));
    final node = tester.getRect(find.byType(CourseNode));
    final glyph = tester.getRect(drawn);
    expect(node.contains(glyph.center), isTrue);
    expect(glyph.width, lessThan(node.width));
    expect(glyph.height, lessThan(node.height));
    expect(tester.takeException(), isNull);
  });

  testWidgets('reports taps and names itself to TalkBack', (tester) async {
    final semantics = tester.ensureSemantics();
    var taps = 0;
    await showKit(tester, CourseNode(state: CourseNodeState.current, semanticLabel: Ta.aboutMe, onTap: () => taps++));
    await tester.tap(find.byType(CourseNode));
    await tester.pumpAndSettle();
    expect(taps, 1);
    expect(tester.getSemantics(find.byType(CourseNode)), isSemantics(label: Ta.aboutMe, isButton: true));
    semantics.dispose();
  });

  testWidgets('unlocking: the shackle opens, the lock flies off, the node lands open', (tester) async {
    await showKit(tester, const CourseNode(state: CourseNodeState.locked));
    await showKit(tester, const CourseNode(state: CourseNodeState.current));
    await tester.pump();

    await tester.pump(Motion.unlockShackle);
    final lock = painters<LockPainter>(tester).single;
    expect(lock.open, greaterThan(0.9), reason: 'the shackle is up');

    final rest = tester.getCenter(find.byType(CourseNode));
    var lifted = false;
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      lifted |= painters<LockPainter>(tester).isEmpty;
    }
    expect(lifted, isTrue, reason: 'the lock is gone by mid-jump');
    expect(tester.getCenter(find.byType(CourseNode)), rest, reason: 'the node jumps inside its own box');

    await tester.pumpAndSettle();
    expect(painters<LockPainter>(tester), isEmpty);
    expect(painters<PlayPainter>(tester), hasLength(1));
  });

  testWidgets('reduced motion: opens at once', (tester) async {
    await showKit(tester, const CourseNode(state: CourseNodeState.locked), still: true);
    await showKit(tester, const CourseNode(state: CourseNodeState.current), still: true);
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
    expect(painters<LockPainter>(tester), isEmpty);
    expect(painters<PlayPainter>(tester), hasLength(1));
  });
}
