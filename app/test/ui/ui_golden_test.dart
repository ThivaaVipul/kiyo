// Key frames of the UI kit and its motions as goldens, so later changes
// can't break the look unnoticed. Text renders a little differently on each
// OS, so CI skips the golden tag and they run locally. Refresh on purpose with:
//   flutter test --update-goldens test/ui/ui_golden_test.dart
@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/ui/answer_choice.dart';
import 'package:kiyo/ui/celebration_burst.dart';
import 'package:kiyo/ui/course_node.dart';
import 'package:kiyo/ui/course_path.dart';
import 'package:kiyo/ui/feedback_panel.dart';
import 'package:kiyo/ui/kiyo_button.dart';
import 'package:kiyo/ui/lesson_progress_bar.dart';
import 'package:kiyo/ui/streak_flame.dart';

import '../support/art_harness.dart';
import 'ui_harness.dart';

void main() {
  setUpAll(loadFonts);

  Future<void> expectFrame(String name) => expectLater(find.byKey(captureKey), matchesGoldenFile('goldens/$name.png'));

  /// Shows [before], swaps in [after] (as a state change), and stops [at] into its motion.
  Future<void> midMotion(
    WidgetTester tester,
    Size size,
    Widget before,
    Widget after,
    Duration at, {
    EdgeInsets padding = const EdgeInsets.all(16),
  }) async {
    await showKit(tester, before, size: size, padding: padding);
    await showKit(tester, after, size: size, padding: padding);
    // The motion starts on this frame; poses are functions of time, so jump straight to [at].
    await tester.pump();
    await tester.pump(at);
  }

  Widget choices(AnswerState left, AnswerState right) => Row(
    children: [
      Expanded(
        child: AnswerChoice(label: Ta.hello, state: left),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: AnswerChoice(label: Ta.sorry, state: right),
      ),
    ],
  );

  FeedbackPanel panel({required bool right}) => FeedbackPanel(
    right: right,
    title: right ? Ta.right : Ta.wrong,
    line: right ? Ta.helloLine : '${Ta.rightAnswer}: ${Ta.hello}',
    continueLabel: Ta.continueLabel,
    onContinue: () {},
  );

  testWidgets('buttons, one held down', (tester) async {
    await showKit(
      tester,
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          KiyoButton(label: Ta.continueLabel, onPressed: () {}),
          const SizedBox(height: 12),
          KiyoButton(key: const ValueKey('held'), label: Ta.start, tone: KiyoButtonTone.coral, onPressed: () {}),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: KiyoButton(label: Ta.okay, tone: KiyoButtonTone.plain, onPressed: () {}),
              ),
              const SizedBox(width: 12),
              const Expanded(child: KiyoButton(label: Ta.continueLabel, onPressed: null)),
            ],
          ),
        ],
      ),
      size: const Size(360, 280),
    );
    final finger = await tester.startGesture(tester.getCenter(find.byKey(const ValueKey('held'))));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await expectFrame('buttons');
    await finger.up();
    await tester.pumpAndSettle();
  });

  testWidgets('answer states', (tester) async {
    await showKit(
      tester,
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          choices(AnswerState.idle, AnswerState.selected),
          const SizedBox(height: 16),
          choices(AnswerState.right, AnswerState.wrong),
        ],
      ),
      size: const Size(360, 230),
    );
    await expectFrame('choices');
  });

  testWidgets('right, mid tick and sparkles', (tester) async {
    await midMotion(
      tester,
      const Size(360, 150),
      choices(AnswerState.idle, AnswerState.idle),
      choices(AnswerState.right, AnswerState.idle),
      const Duration(milliseconds: 280),
      // Room above for the sparkles.
      padding: const EdgeInsets.fromLTRB(16, 46, 16, 16),
    );
    await expectFrame('choice_right_mid');
  });

  testWidgets('wrong, mid shake', (tester) async {
    await midMotion(
      tester,
      const Size(360, 120),
      choices(AnswerState.idle, AnswerState.idle),
      choices(AnswerState.idle, AnswerState.wrong),
      const Duration(milliseconds: 70),
    );
    await expectFrame('choice_wrong_mid');
  });

  for (final right in [true, false]) {
    testWidgets('feedback panel, ${right ? 'right' : 'wrong'}', (tester) async {
      await showKit(
        tester,
        panel(right: right),
        size: const Size(360, 250),
        padding: EdgeInsets.zero,
        alignment: Alignment.bottomCenter,
      );
      await tester.pumpAndSettle();
      await expectFrame(right ? 'panel_right' : 'panel_wrong');
    });
  }

  testWidgets('progress, mid shine', (tester) async {
    await midMotion(
      tester,
      const Size(360, 60),
      const LessonProgressBar(value: 0.4),
      const LessonProgressBar(value: 0.6),
      const Duration(milliseconds: 900),
    );
    await expectFrame('progress_shine');
  });

  testWidgets('streak, mid roll', (tester) async {
    await midMotion(
      tester,
      const Size(220, 90),
      const StreakFlame(count: 3, size: 40, label: Ta.days),
      const StreakFlame(count: 4, size: 40, label: Ta.days),
      const Duration(milliseconds: 190),
    );
    await expectFrame('streak_roll');
  });

  testWidgets('course nodes', (tester) async {
    await showKit(
      tester,
      const Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          CourseNode(state: CourseNodeState.done),
          CourseNode(state: CourseNodeState.current),
          CourseNode(state: CourseNodeState.locked),
        ],
      ),
      size: const Size(360, 160),
    );
    await expectFrame('nodes');
  });

  for (final (name, at) in [('unlock_jump', 480), ('unlock_landed', 760)]) {
    testWidgets('unlock, ${name.split('_').last}', (tester) async {
      await midMotion(
        tester,
        const Size(180, 180),
        const CourseNode(state: CourseNodeState.locked),
        const CourseNode(state: CourseNodeState.current),
        Duration(milliseconds: at),
      );
      await expectFrame(name);
    });
  }

  testWidgets('course path with the callout', (tester) async {
    await showKit(
      tester,
      CoursePath(
        steps: [
          CourseStep(title: Ta.firstWords, detail: Ta.phrases(9), state: CourseNodeState.done),
          CourseStep(title: Ta.aboutMe, detail: Ta.phrases(9), state: CourseNodeState.current),
          const CourseStep(title: Ta.numbers, state: CourseNodeState.locked),
          const CourseStep(title: Ta.money, state: CourseNodeState.locked),
        ],
        callout: CourseCallout(
          eyebrow: Ta.lesson2,
          title: Ta.aboutMe,
          detail: Ta.phrases(9),
          action: Ta.start,
          onAction: () {},
        ),
      ),
      size: const Size(360, 760),
      alignment: Alignment.topCenter,
    );
    await expectFrame('path');
  });

  testWidgets('celebration, mid-air', (tester) async {
    await showKit(
      tester,
      const CelebrationBurst(seed: 3, origin: Alignment(0, 0.6)),
      size: const Size(300, 420),
      padding: EdgeInsets.zero,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    await expectFrame('celebration_mid');
  });

  testWidgets('dark', (tester) async {
    await showKit(
      tester,
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          choices(AnswerState.right, AnswerState.wrong),
          const SizedBox(height: 16),
          KiyoButton(label: Ta.continueLabel, onPressed: () {}),
          const SizedBox(height: 16),
          const LessonProgressBar(value: 0.5),
          const SizedBox(height: 16),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              StreakFlame(count: 3),
              CourseNode(state: CourseNodeState.done, size: 56),
              CourseNode(state: CourseNodeState.current, size: 56),
              CourseNode(state: CourseNodeState.locked, size: 56),
            ],
          ),
        ],
      ),
      size: const Size(360, 360),
      dark: true,
    );
    await expectFrame('dark');
  });

  testWidgets('Tamil at text scale 2', (tester) async {
    await showKit(
      tester,
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          choices(AnswerState.right, AnswerState.wrong),
          const SizedBox(height: 16),
          KiyoButton(label: Ta.continueLabel, onPressed: () {}),
        ],
      ),
      size: const Size(360, 300),
      textScale: 2,
    );
    await expectFrame('tamil_large');
  });
}
