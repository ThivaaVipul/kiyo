import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/core/feedback/feedback.dart';
import 'package:kiyo/core/progress/progress_store.dart';
import 'package:kiyo/features/lesson/cubit/session_cubit.dart';
import 'package:kiyo/features/lesson/exercises.dart';
import 'package:kiyo/features/lesson/practice/pick_letter_view.dart';
import 'package:kiyo/features/lesson/widgets/lesson_kit.dart';
import 'package:kiyo/features/letters/widgets/letter_card.dart';
import 'package:kiyo/ui/answer_choice.dart';
import 'package:kiyo/ui/feedback_panel.dart';

import '../../../support/art_harness.dart';
import '../../../ui/ui_harness.dart';
import '../../signs/reading_samples.dart';
import '../session_helpers.dart';
import 'practice_harness.dart';
import 'reading_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(loadFonts);

  const check = ValueKey('check');

  /// Opens the sample letter set's practice at its first [PickLetter] that passes [where] and shows it.
  Future<Reading> show(
    WidgetTester tester, {
    bool Function(PickLetter question)? where,
    String language = 'ta',
    double textScale = 1,
    Size size = const Size(412, 915),
  }) async {
    usePhone(tester, size);
    final reading = Reading();
    await reading.open(tester);
    await reading.reach<PickLetter>(where: where);
    await tester.pumpWidget(practiceScreen(reading.cubit, language: language, textScale: textScale));
    await tester.pump();
    return reading;
  }

  Future<void> tap(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await tester.pump();
    await tester.tap(target);
    // Twice: the tap's rebuild, then the cues the cubit plays without waiting.
    await tester.pump();
    await tester.pump();
  }

  AnswerChoice choiceAt(WidgetTester tester, Reading reading, int i) =>
      tester.widget<AnswerChoice>(option(reading.state, i));

  testWidgets('the letter large and four sounds in Tamil letters; a right pick gets the verdict and a good rating', (
    tester,
  ) async {
    final reading = await show(tester);
    final l = wordsIn('ta');
    final pick = reading.state.current as PickLetter;
    final at = reading.state.exercise;
    final rights = reading.plays(Cue.right);
    expect(find.byType(PickLetterView), findsOneWidget);
    expect(find.text(l.practicePickLetter), findsOneWidget);
    expect(tester.widget<LetterTile>(find.byType(LetterTile)).letter, pick.phrase.si);
    expect(find.text(pick.phrase.si), findsOneWidget);
    for (final (i, sound) in pick.options.indexed) {
      expect(choiceAt(tester, reading, i).label, plainLetters(sound.ta));
    }
    expect(checkButton(tester)!.onPressed, isNull);

    await tap(tester, option(reading.state, pick.answer));
    expect(choiceAt(tester, reading, pick.answer).state, AnswerState.selected);
    expect(checkButton(tester)!.onPressed, isNotNull);

    await tap(tester, find.byKey(check));
    final panel = verdict(tester)!;
    expect((panel.right, panel.title), (true, l.practiceRight));
    expect(choiceAt(tester, reading, pick.answer).state, AnswerState.right);
    expect(choiceAt(tester, reading, pick.answer).onTap, isNull);
    expect(reading.plays(Cue.right), rights + 1);
    expect(reading.progress.answers.last, (pick.phrase.id, Rating.good));
    expect(reading.clips.played, isEmpty, reason: 'letters have no clips');

    await tap(tester, find.descendant(of: find.byType(FeedbackPanel), matching: find.text(l.lessonContinue)));
    expect(reading.state.exercise, at + 1);
  });

  testWidgets('a voiced letter with an "ae" sound: both marks show small and raised, none as a missing glyph', (
    tester,
  ) async {
    final reading = await show(tester, where: (q) => q.phrase.si == Letters.gaee.si);
    final pick = reading.state.current as PickLetter;
    final label = choiceAt(tester, reading, pick.answer).label;
    expect(label, plainLetters(Letters.gaee.ta));
    expect(label, contains(String.fromCharCode(0xB3)));
    expect(label, contains(String.fromCharCode(0xAA)));
    expect(label, isNot(contains(String.fromCharCode(0x1D43))));
  });

  testWidgets('a wrong pick, in English: the sounds in English letters, the answer shown, and the letter comes back', (
    tester,
  ) async {
    final reading = await show(tester, language: 'en');
    final l = wordsIn('en');
    final pick = reading.state.current as PickLetter;
    final wrong = (pick.answer + 1) % pick.options.length;
    final count = reading.state.exercises.length;
    expect(find.text(l.practicePickLetter), findsOneWidget);
    for (final (i, sound) in pick.options.indexed) {
      expect(choiceAt(tester, reading, i).label, sound.en);
    }

    await tap(tester, option(reading.state, wrong));
    await tap(tester, find.byKey(check));
    final panel = verdict(tester)!;
    expect((panel.right, panel.title), (false, l.practiceAnswer));
    expect(panel.line, '${pick.phrase.si}\n${pick.phrase.lettersEn}');
    expect(choiceAt(tester, reading, wrong).state, AnswerState.wrong);
    expect(choiceAt(tester, reading, pick.answer).state, AnswerState.right);
    expect(reading.plays(Cue.wrong), 1);
    expect(reading.progress.answers.last, (pick.phrase.id, Rating.again));
    expect(reading.state.exercises.length, count + 1, reason: 'a miss comes back at the end');
  });

  testWidgets('at double text size on a small phone, every letter question in Tamil fits with no word split', (
    tester,
  ) async {
    final reading = await show(tester, textScale: 2, size: smallPhone);
    final l = wordsIn('ta');
    void unsplit(String text) =>
        expect(lineCount(tester, find.text(text).first), lessThanOrEqualTo(wordCount(text)), reason: text);
    var asked = 0;
    while (reading.state.current is PickLetter) {
      final pick = reading.state.current as PickLetter;
      expect(tester.takeException(), isNull);
      unsplit(l.practicePickLetter);
      unsplit(pick.phrase.si);
      pick.options.map((sound) => plainLetters(sound.ta)).forEach(unsplit);
      asked++;
      await answer(reading.cubit, right: true);
      await reading.cubit.next();
      // Twice: the next question, then the last one gone from the switcher.
      await tester.pump();
      await tester.pump();
    }
    expect(asked, sampleLetterSet.letters.length);
    expect(reading.state.stage, SessionStage.practice, reason: 'the words are read next');
  });
}
