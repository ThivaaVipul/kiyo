import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/app/motion.dart';
import 'package:kiyo/app/theme.dart';
import 'package:kiyo/core/feedback/feedback.dart';
import 'package:kiyo/core/progress/progress_store.dart';
import 'package:kiyo/features/lesson/cubit/session_cubit.dart';
import 'package:kiyo/features/lesson/exercises.dart';
import 'package:kiyo/features/lesson/practice/practice_kit.dart';
import 'package:kiyo/features/lesson/widgets/lesson_kit.dart';
import 'package:kiyo/ui/answer_choice.dart';
import 'package:kiyo/ui/feedback_panel.dart';

import '../../../support/art_harness.dart';
import '../../../ui/ui_harness.dart';
import '../session_helpers.dart';
import 'practice_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(loadFonts);

  const check = ValueKey('check');

  /// Opens [lesson]'s practice at its first [T] and shows it.
  Future<Practice> show<T extends Exercise>(
    WidgetTester tester, {
    String lesson = 'hello',
    String language = 'ta',
    double textScale = 1,
    bool motion = false,
    Size size = const Size(412, 915),
  }) async {
    usePhone(tester, size);
    final practice = Practice(lesson: lesson);
    await practice.open(tester);
    await practice.reach<T>();
    await tester.pumpWidget(practiceScreen(practice.cubit, language: language, textScale: textScale, motion: motion));
    await tester.pump();
    return practice;
  }

  Future<void> tap(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await tester.pump();
    await tester.tap(target);
    // Twice: the tap's rebuild, then the cues the cubit plays without waiting.
    await tester.pump();
    await tester.pump();
  }

  AnswerChoice choiceAt(WidgetTester tester, Practice practice, int i) =>
      tester.widget<AnswerChoice>(option(practice.state, i));

  Finder continueIn(String language) =>
      find.descendant(of: find.byType(FeedbackPanel), matching: find.text(wordsIn(language).lessonContinue));

  group('listen and pick the meaning', () {
    testWidgets('Check waits for a pick; a right one gets the cheer, its sound and a good rating', (tester) async {
      final practice = await show<PickMeaning>(tester);
      final l = wordsIn('ta');
      final pick = practice.state.current as PickMeaning;
      final at = practice.state.exercise;
      final rights = practice.plays(Cue.right);
      expect(find.text(l.practicePickMeaning), findsOneWidget);
      for (final (i, meaning) in pick.options.indexed) {
        expect(choiceAt(tester, practice, i).label, meaning.ta);
      }
      expect(checkButton(tester)!.onPressed, isNull);

      await tap(tester, option(practice.state, pick.answer));
      expect(choiceAt(tester, practice, pick.answer).state, AnswerState.selected);
      expect(checkButton(tester)!.onPressed, isNotNull);

      await tap(tester, find.byKey(check));
      final panel = verdict(tester)!;
      expect((panel.right, panel.title), (true, l.practiceRight));
      expect(panel.line, '${pick.phrase.si}  =  ${pick.phrase.meaning.ta}');
      expect(panel.continueLabel, l.lessonContinue);
      expect(choiceAt(tester, practice, pick.answer).state, AnswerState.right);
      expect(choiceAt(tester, practice, pick.answer).onTap, isNull);
      expect(checkButton(tester), isNull);
      expect(practice.plays(Cue.right), rights + 1, reason: 'the cubit plays it, once');
      expect(practice.plays(Cue.wrong), 0);
      expect(practice.progress.answers.last, (pick.phrase.id, Rating.good));

      await tap(tester, continueIn('ta'));
      expect(practice.state.exercise, at + 1);
      expect(verdict(tester), isNull);
      expect(checkButton(tester)!.onPressed, isNull);
    });

    testWidgets('a wrong pick, in English, shows the answer in Sinhala with its helper letters', (tester) async {
      final practice = await show<PickMeaning>(tester, language: 'en');
      final l = wordsIn('en');
      final pick = practice.state.current as PickMeaning;
      final wrong = (pick.answer + 1) % pick.options.length;
      final count = practice.state.exercises.length;
      expect(find.text(l.practicePickMeaning), findsOneWidget);
      expect(choiceAt(tester, practice, wrong).label, pick.options[wrong].en);

      await tap(tester, option(practice.state, wrong));
      await tap(tester, find.byKey(check));
      final panel = verdict(tester)!;
      expect((panel.right, panel.title), (false, l.practiceAnswer));
      expect(panel.line, '${pick.phrase.si}\n${pick.phrase.lettersEn}');
      expect(choiceAt(tester, practice, wrong).state, AnswerState.wrong);
      expect(choiceAt(tester, practice, pick.answer).state, AnswerState.right);
      expect(practice.plays(Cue.wrong), 1);
      expect(practice.progress.answers.last, (pick.phrase.id, Rating.again));
      expect(practice.state.exercises.length, count + 1, reason: 'a miss comes back at the end');
    });
  });

  group('build the sentence', () {
    testWidgets('tiles go up and come back, and Check waits for every tile', (tester) async {
      final practice = await show<BuildSentence>(tester);
      final l = wordsIn('ta');
      final build = practice.state.current as BuildSentence;
      final taps = practice.plays(Cue.tap);
      final rights = practice.plays(Cue.right);
      expect(find.text(l.practiceBuild), findsOneWidget);
      expect(find.text(build.phrase.meaning.ta), findsOneWidget);
      for (final (i, tile) in build.tiles.indexed) {
        final inBank = bankTile(practice.state, i);
        expect(find.descendant(of: inBank, matching: find.text(tile.si)), findsOneWidget);
        expect(find.descendant(of: inBank, matching: find.text(tile.ta!, findRichText: true)), findsOneWidget);
      }
      expect(checkButton(tester)!.onPressed, isNull);

      await tap(tester, bankTile(practice.state, 0));
      expect(practice.state.placed, [0]);
      expect(placedTile(practice.state, 0), findsOneWidget);
      expect(tester.widget<WordTile>(bankTile(practice.state, 0)).hollow, isTrue);
      expect(tester.widget<WordTile>(bankTile(practice.state, 0)).onTap, isNull);
      expect(practice.plays(Cue.tap), taps + 1);

      await tap(tester, placedTile(practice.state, 0));
      expect(practice.state.placed, isEmpty);
      expect(placedTile(practice.state, 0), findsNothing);
      expect(tester.widget<WordTile>(bankTile(practice.state, 0)).hollow, isFalse);

      final order = rightTiles(build);
      for (final tile in order.take(order.length - 1)) {
        await tap(tester, bankTile(practice.state, tile));
      }
      expect(checkButton(tester)!.onPressed, isNull, reason: 'a tile is left');
      await tap(tester, bankTile(practice.state, order.last));
      expect(practice.state.placed, order);
      expect(checkButton(tester)!.onPressed, isNotNull);

      await tap(tester, find.byKey(check));
      final panel = verdict(tester)!;
      expect((panel.right, panel.title), (true, l.practiceRight));
      expect(panel.line, '${build.phrase.si}  =  ${build.phrase.meaning.ta}');
      expect(practice.plays(Cue.right), rights + 1);
      expect(practice.progress.answers.last, (build.phrase.id, Rating.good));
      for (final tile in order) {
        final placed = tester.widget<WordTile>(placedTile(practice.state, tile));
        expect(placed.tone, KiyoColors.light.teal);
        expect(placed.onTap, isNull);
      }

      // Once the right cue has had its moment, the sentence built right is said back.
      final said = practice.clips.played.length;
      await tester.pump(SessionCubit.sayBackAfter);
      expect(practice.clips.played.length, said + 1);
      expect(practice.clips.played.last, (build.clip, 1.0));
    });

    testWidgets('a wrong order, in English, shows the sentence with its English letters', (tester) async {
      final practice = await show<BuildSentence>(tester, language: 'en');
      final l = wordsIn('en');
      final build = practice.state.current as BuildSentence;
      expect(find.text(build.phrase.meaning.en), findsOneWidget);
      expect(find.descendant(of: bankTile(practice.state, 0), matching: find.text(build.tiles[0].en!)), findsOneWidget);
      // The tiles as dealt are never in the sentence's order.
      for (var i = 0; i < build.tiles.length; i++) {
        await tap(tester, bankTile(practice.state, i));
      }
      await tap(tester, find.byKey(check));
      final panel = verdict(tester)!;
      expect((panel.right, panel.title), (false, l.practiceAnswer));
      expect(panel.line, '${build.phrase.si}\n${build.phrase.lettersEn}');
      expect(practice.plays(Cue.wrong), 1);
      expect(practice.progress.answers.last, (build.phrase.id, Rating.again));
      expect(tester.widget<WordTile>(placedTile(practice.state, 0)).tone, KiyoColors.light.coral);
    });
  });

  group('listen and reply', () {
    testWidgets('the line said, then the replies in Sinhala with Tamil letters; a right one', (tester) async {
      final practice = await show<PickReply>(tester);
      final l = wordsIn('ta');
      final reply = practice.state.current as PickReply;
      final rights = practice.plays(Cue.right);
      expect(find.text(l.practicePickReply), findsOneWidget);
      expect(find.text(reply.prompt.si), findsOneWidget);
      expect(find.text(reply.prompt.lettersTa, findRichText: true), findsOneWidget);
      for (final (i, line) in reply.options.indexed) {
        expect(choiceAt(tester, practice, i).label, '${line.si}\n${plainLetters(line.lettersTa)}');
      }

      await tap(tester, option(practice.state, reply.answer));
      await tap(tester, find.byKey(check));
      final panel = verdict(tester)!;
      expect((panel.right, panel.title), (true, l.practiceRight));
      expect(panel.line, '${reply.phrase.si}  =  ${reply.phrase.meaning.ta}');
      expect(practice.plays(Cue.right), rights + 1);
      expect(practice.progress.answers.last, (reply.phrase.id, Rating.good));
    });

    testWidgets('a wrong reply brings the right one into view above the verdict', (tester) async {
      final practice = await show<PickReply>(tester, language: 'en', size: const Size(360, 760));
      final l = wordsIn('en');
      final reply = practice.state.current as PickReply;
      final wrong = reply.answer == 0 ? 1 : 0;
      expect(choiceAt(tester, practice, wrong).label, '${reply.options[wrong].si}\n${reply.options[wrong].lettersEn}');

      await tap(tester, option(practice.state, wrong));
      await tap(tester, find.byKey(check));
      await tester.pump();
      final panel = verdict(tester)!;
      expect((panel.right, panel.title), (false, l.practiceAnswer));
      expect(panel.line, '${reply.phrase.si}\n${reply.phrase.lettersEn}');
      expect(practice.plays(Cue.wrong), 1);
      expect(practice.progress.answers.last, (reply.phrase.id, Rating.again));
      final right = tester.getRect(option(practice.state, reply.answer));
      expect(right.top, greaterThanOrEqualTo(tester.getRect(find.byType(Scrollable).first).top));
      expect(right.bottom, lessThanOrEqualTo(tester.getRect(find.byType(FeedbackPanel)).top));
    });
  });

  testWidgets('in motion, the verdict rises before Continue takes a tap, and the next question fades in', (
    tester,
  ) async {
    final practice = await show<PickMeaning>(tester, motion: true);
    final pick = practice.state.current as PickMeaning;
    final at = practice.state.exercise;
    await tap(tester, option(practice.state, pick.answer));
    await tap(tester, find.byKey(check));
    await tester.tap(continueIn('ta'), warnIfMissed: false);
    await tester.pump();
    expect(practice.state.exercise, at, reason: 'the panel is still rising');

    await tester.pump(Motion.panelDelay + Motion.panelRise);
    await tester.tap(continueIn('ta'));
    await tester.pump();
    expect(practice.state.exercise, at + 1);
    expect(find.byType(SingleChildScrollView), findsNWidgets(2), reason: 'the last question fades out');
    // The faded question leaves on the first frame past the fade.
    await tester.pump(Motion.blend);
    await tester.pump(frameTime(1));
    expect(find.byType(SingleChildScrollView), findsOneWidget);
  });

  testWidgets('at double text size on a small phone, every question in Tamil fits with no word split', (tester) async {
    final practice = await show<PickMeaning>(tester, lesson: 'about-me', textScale: 2, size: smallPhone);
    final l = wordsIn('ta');
    void unsplit(String text) => expect(
      lineCount(tester, find.text(text, findRichText: true).first),
      lessThanOrEqualTo(wordCount(text)),
      reason: text,
    );
    final kinds = <Type>{};
    while (practice.state.stage == SessionStage.practice) {
      final question = practice.state.current;
      kinds.add(question.runtimeType);
      expect(tester.takeException(), isNull);
      switch (question) {
        case PickMeaning(:final options):
          unsplit(l.practicePickMeaning);
          options.map((meaning) => meaning.ta).forEach(unsplit);
        case BuildSentence(:final phrase):
          unsplit(l.practiceBuild);
          unsplit(phrase.meaning.ta);
        // Checked by their views' own tests.
        case PickLetter() || ReadSign() || SayPhrase():
          break;
        case PickReply(:final options):
          unsplit(l.practicePickReply);
          for (final line in options) {
            unsplit('${line.si}\n${plainLetters(line.lettersTa)}');
          }
      }
      await answer(practice.cubit, right: false);
      await tester.pump();
      expect(tester.takeException(), isNull);
      unsplit(verdict(tester)!.line!);
      await practice.cubit.next();
      await tester.pump();
      if (practice.state.current.retry) break;
    }
    expect(kinds, {PickMeaning, BuildSentence, PickReply});
  });
}
