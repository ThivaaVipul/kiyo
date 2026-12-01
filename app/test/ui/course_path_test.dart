import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/ui/course_node.dart';
import 'package:kiyo/ui/course_path.dart';

import 'ui_harness.dart';

void main() {
  setUpAll(loadFonts);

  List<CourseStep> steps({CourseNodeState second = CourseNodeState.current}) => [
    CourseStep(title: Ta.firstWords, detail: Ta.phrases(9), state: CourseNodeState.done),
    CourseStep(title: Ta.aboutMe, detail: Ta.phrases(9), state: second),
    const CourseStep(title: Ta.numbers, state: CourseNodeState.locked),
    const CourseStep(title: Ta.money, state: CourseNodeState.locked),
  ];

  Widget path({ValueChanged<int>? onOpen, Widget? callout, CourseNodeState second = CourseNodeState.current}) =>
      SingleChildScrollView(
        child: CoursePath(
          steps: steps(second: second),
          onOpen: onOpen,
          callout: callout,
        ),
      );

  final callout = CourseCallout(
    eyebrow: Ta.lesson2,
    title: Ta.aboutMe,
    detail: Ta.phrases(9),
    action: Ta.start,
    onAction: () {},
  );

  testWidgets('shows each step, and only open steps take a tap', (tester) async {
    final opened = <int>[];
    await showKit(tester, path(onOpen: opened.add), alignment: Alignment.topCenter);
    for (final title in [Ta.firstWords, Ta.aboutMe, Ta.numbers, Ta.money]) {
      expect(find.text(title), findsOneWidget);
    }
    for (final i in [3, 2, 1, 0]) {
      await tester.tap(find.byType(CourseNode).at(i), warnIfMissed: false);
      await tester.pumpAndSettle();
    }
    expect(opened, [1, 0]);
  });

  testWidgets('nodes swing between the sides, labels beside them', (tester) async {
    await showKit(tester, path(), alignment: Alignment.topCenter);
    final nodes = find.byType(CourseNode);
    final first = tester.getCenter(nodes.at(0));
    final second = tester.getCenter(nodes.at(1));
    expect(first.dx, lessThan(second.dx));
    expect(second.dy, greaterThan(first.dy));
    expect(tester.getCenter(find.text(Ta.firstWords)).dx, greaterThan(first.dx));
    expect(tester.getCenter(find.text(Ta.aboutMe)).dx, lessThan(second.dx));
  });

  testWidgets('a callout centres the current step and sits under it', (tester) async {
    await showKit(tester, path(callout: callout), alignment: Alignment.topCenter);
    final node = tester.getRect(find.byType(CourseNode).at(1));
    final card = tester.getRect(find.byType(CourseCallout));
    final page = tester.getRect(find.byType(CoursePath));
    expect(node.center.dx, closeTo(page.center.dx, 1));
    expect(card.top, greaterThan(node.bottom));
    expect(card.center.dx, closeTo(node.center.dx, 1));
    // The callout replaces the current step's own label.
    expect(find.text(Ta.aboutMe), findsOneWidget);
    expect(tester.getRect(find.text(Ta.aboutMe)).top, greaterThan(card.top));
    expect(tester.getRect(find.byType(CourseNode).at(2)).top, greaterThan(card.bottom));
  });

  testWidgets('a step that unlocks plays its unlock in place', (tester) async {
    await showKit(tester, path(second: CourseNodeState.locked), alignment: Alignment.topCenter);
    await showKit(tester, path(second: CourseNodeState.current), alignment: Alignment.topCenter);
    await tester.pump();
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pumpAndSettle();
  });

  for (final rtl in [false, true]) {
    testWidgets('Tamil at text scale 2 fits${rtl ? ', right to left' : ''}', (tester) async {
      await showKit(
        tester,
        Directionality(
          textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
          child: path(callout: callout),
        ),
        textScale: 2,
        alignment: Alignment.topCenter,
      );
      expect(tester.takeException(), isNull);
      for (final text in [Ta.firstWords, Ta.numbers, Ta.money, Ta.start, Ta.lesson2]) {
        expect(lineCount(tester, find.text(text)), lessThanOrEqualTo(wordCount(text)), reason: text);
      }
    });
  }
}
