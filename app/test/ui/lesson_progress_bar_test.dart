import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/app/motion.dart';
import 'package:kiyo/ui/lesson_progress_bar.dart';

import 'ui_harness.dart';

void main() {
  setUpAll(loadFonts);

  Widget bar(double value) => LessonProgressBar(value: value, semanticsLabel: 'progress');

  testWidgets('tells TalkBack how far through the lesson it is', (tester) async {
    final semantics = tester.ensureSemantics();
    await showKit(tester, bar(0.4));
    expect(tester.getSemantics(find.byType(LessonProgressBar)), isSemantics(label: 'progress', value: '40%'));
    await showKit(tester, bar(1.3));
    expect(tester.getSemantics(find.byType(LessonProgressBar)), isSemantics(value: '100%'));
    semantics.dispose();
  });

  testWidgets('a step up fills after the delay, shines, and stops', (tester) async {
    await showKit(tester, bar(0.4));
    expect(tester.hasRunningAnimations, isFalse);
    await showKit(tester, bar(0.6));
    await tester.pump();
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pump(Motion.progressDelay + Motion.progressShineDelay + Motion.progressShine);
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('reduced motion: jumps to the new value', (tester) async {
    await showKit(tester, bar(0.4), still: true);
    await showKit(tester, bar(0.6), still: true);
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('is as tall as asked, whatever the text size', (tester) async {
    await showKit(tester, bar(0.5), textScale: 2);
    expect(tester.getSize(find.byType(LessonProgressBar)).height, 16);
  });
}
