import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/core/content/content.dart';
import 'package:kiyo/core/feedback/feedback.dart';
import 'package:kiyo/core/progress/progress_store.dart';
import 'package:kiyo/features/lesson/cubit/session_cubit.dart';
import 'package:kiyo/features/lesson/exercises.dart';
import 'package:kiyo/features/lesson/practice/read_sign_view.dart';
import 'package:kiyo/features/signs/sign_board.dart';
import 'package:kiyo/ui/answer_choice.dart';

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

  /// Opens the sample letter set's practice at its first [ReadSign] that passes [where] and shows it.
  Future<Reading> show(
    WidgetTester tester, {
    bool Function(ReadSign question)? where,
    String language = 'ta',
    double textScale = 1,
    Size size = const Size(412, 915),
  }) async {
    usePhone(tester, size);
    final reading = Reading();
    await reading.open(tester);
    await reading.reach<ReadSign>(where: where);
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

  testWidgets('a bus board in Tamil, nothing said first; read right, the verdict, a good rating, the word said back', (
    tester,
  ) async {
    final reading = await show(tester, where: (q) => q.sign?.kind == SignKind.bus);
    final l = wordsIn('ta');
    final read = reading.state.current as ReadSign;
    final rights = reading.plays(Cue.right);
    expect(find.byType(ReadSignView), findsOneWidget);
    expect(find.text(l.practiceReadSign), findsOneWidget);
    final board = tester.widget<SignBoard>(find.byType(SignBoard));
    expect((board.word, board.sign), (read.phrase, Boards.colomboBus));
    expect(find.text(read.phrase.si), findsOneWidget);
    expect(find.text(Boards.colomboBus.extra!), findsOneWidget);
    for (final (i, meaning) in read.options.indexed) {
      expect(choiceAt(tester, reading, i).label, meaning.ta);
    }
    expect(reading.clips.played, isEmpty, reason: 'the point is reading');
    expect(checkButton(tester)!.onPressed, isNull);

    await tap(tester, option(reading.state, read.answer));
    await tap(tester, find.byKey(check));
    final panel = verdict(tester)!;
    expect((panel.right, panel.title), (true, l.practiceRight));
    expect(panel.line, '${read.phrase.si}  =  ${read.phrase.meaning.ta}');
    expect(choiceAt(tester, reading, read.answer).state, AnswerState.right);
    expect(reading.plays(Cue.right), rights + 1);
    expect(reading.progress.answers.last, (read.phrase.id, Rating.good));

    await tester.pump(SessionCubit.sayBackAfter);
    expect(reading.clips.played.last, (read.clip, 1.0));
  });

  testWidgets('a word with no board is read off a plain notice; a wrong pick in English, and nothing said', (
    tester,
  ) async {
    final reading = await show(tester, where: (q) => q.sign == null, language: 'en');
    final l = wordsIn('en');
    final read = reading.state.current as ReadSign;
    final wrong = (read.answer + 1) % read.options.length;
    final count = reading.state.exercises.length;
    expect(tester.widget<SignBoard>(find.byType(SignBoard)).kind, SignKind.notice);
    expect(find.text(l.practiceReadSign), findsOneWidget);
    for (final (i, meaning) in read.options.indexed) {
      expect(choiceAt(tester, reading, i).label, meaning.en);
    }

    await tap(tester, option(reading.state, wrong));
    await tap(tester, find.byKey(check));
    final panel = verdict(tester)!;
    expect((panel.right, panel.title), (false, l.practiceAnswer));
    expect(panel.line, '${read.phrase.si}\n${read.phrase.lettersEn}');
    expect(choiceAt(tester, reading, wrong).state, AnswerState.wrong);
    expect(choiceAt(tester, reading, read.answer).state, AnswerState.right);
    expect(reading.plays(Cue.wrong), 1);
    expect(reading.progress.answers.last, (read.phrase.id, Rating.again));
    expect(reading.state.exercises.length, count + 1, reason: 'a miss comes back at the end');

    await tester.pump(SessionCubit.sayBackAfter);
    expect(reading.clips.played, isEmpty, reason: 'only a word read right is said back');
  });

  testWidgets('at double text size on a small phone, every board and its meanings fit in Tamil, no word split', (
    tester,
  ) async {
    final reading = await show(tester, textScale: 2, size: smallPhone);
    final l = wordsIn('ta');
    void unsplit(String text) =>
        expect(lineCount(tester, find.text(text).first), lessThanOrEqualTo(wordCount(text)), reason: text);
    final kinds = <SignKind>{};
    while (reading.state.stage == SessionStage.practice) {
      final read = reading.state.current as ReadSign;
      kinds.add(read.sign?.kind ?? SignKind.notice);
      expect(tester.takeException(), isNull);
      unsplit(l.practiceReadSign);
      unsplit(read.phrase.si);
      read.options.map((meaning) => meaning.ta).forEach(unsplit);
      final board = tester.getRect(find.byType(SignBoard));
      final words = tester.getRect(find.text(read.phrase.si));
      expect(words.left >= board.left && words.right <= board.right, isTrue, reason: read.phrase.lettersEn);
      await answer(reading.cubit, right: true);
      await reading.cubit.next();
      // Twice: the next question, then the last one gone from the switcher.
      await tester.pump();
      await tester.pump();
    }
    expect(kinds, {SignKind.bus, SignKind.street, SignKind.notice});
  });
}
