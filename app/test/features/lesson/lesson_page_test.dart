import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/core/content/content.dart';
import 'package:kiyo/core/progress/progress_store.dart';
import 'package:kiyo/core/report/report_mistake.dart';
import 'package:kiyo/features/lesson/cubit/session_cubit.dart';
import 'package:kiyo/features/lesson/exercises.dart';
import 'package:kiyo/features/lesson/lesson_page.dart';
import 'package:kiyo/features/lesson/review_page.dart';
import 'package:kiyo/l10n/app_localizations.dart';
import 'package:kiyo/ui/kiyo_button.dart';

import '../../ui/ui_harness.dart';
import 'lesson_harness.dart';
import 'session_helpers.dart';

void main() {
  late AssetContentRepository content;
  late Lesson hello;

  setUpAll(() async {
    await loadFonts();
    content = await loadCourse();
    hello = await content.lesson('hello');
  });

  Future<SessionDeps> showLesson(
    WidgetTester tester, {
    String id = 'hello',
    Locale locale = const Locale('ta'),
    double textScale = 1,
    MistakeReporter reporter = const MistakeReporter(to: ''),
  }) async {
    final deps = SessionDeps(content: content, reporter: reporter);
    await showSession(
      tester,
      deps,
      '/lesson/$id',
      (_) => LessonPage(lessonId: id),
      locale: locale,
      textScale: textScale,
    );
    return deps;
  }

  /// Taps Continue and lets the next stage settle.
  Future<void> tapContinue(WidgetTester tester, AppLocalizations l) async {
    await tester.tap(find.text(l.lessonContinue));
    await tester.pumpAndSettle();
  }

  for (final language in ['ta', 'en']) {
    final l = lookupAppLocalizations(Locale(language));

    group('in $language', () {
      testWidgets('the dialogue shows who speaks and the four lines, and plays the line', (tester) async {
        final deps = await showLesson(tester, locale: Locale(language));
        final first = hello.dialogue.first;
        final phrase = hello.phrases.firstWhere((p) => p.id == first.phrase);
        final speaker = hello.cast[first.speaker]!;
        expect(find.text(speaker.name.of(language)), findsOneWidget);
        expect(find.text(phrase.si), findsOneWidget);
        expect(find.text(phrase.lettersTa, findRichText: true), findsOneWidget);
        expect(find.text(phrase.lettersEn), findsOneWidget);
        expect(find.text(phrase.meaning.of(language)), findsOneWidget);
        expect(deps.player.played.single, (phrase.clips[speaker.voice], 1.0));

        await tester.tap(find.byKey(const ValueKey('slow')));
        await tester.pumpAndSettle();
        expect(deps.player.played.last, (phrase.clips[speaker.voice], SessionCubit.slow));
        await tester.tap(find.text(phrase.si));
        await tester.pumpAndSettle();
        expect(deps.player.played.last, (phrase.clips[speaker.voice], 1.0));
        await tester.tap(find.byKey(const ValueKey('play')));
        await tester.pumpAndSettle();
        expect(deps.player.played, hasLength(4));
      });

      testWidgets('continue walks the lines, then the cards with their tips', (tester) async {
        final deps = await showLesson(tester, locale: Locale(language));
        for (final line in hello.dialogue.skip(1)) {
          await tapContinue(tester, l);
          final phrase = await content.phrase(line.phrase);
          expect(find.text(phrase.si), findsOneWidget);
          expect(deps.player.played.last.$1, phrase.clips[hello.cast[line.speaker]!.voice]);
        }
        final voice = hello.cast[hello.narrator]!.voice;
        for (final phrase in hello.phrases) {
          await tapContinue(tester, l);
          expect(sessionOf(tester).state.stage, SessionStage.cards);
          expect(find.text(phrase.si), findsOneWidget);
          expect(find.text(phrase.meaning.of(language)), findsOneWidget);
          if (phrase.tip case final tip?) expect(find.text(tip.of(language)), findsOneWidget);
          expect(deps.player.played.last, (phrase.clips[voice], 1.0));
        }
        await tapContinue(tester, l);
        expect(sessionOf(tester).state.stage, SessionStage.practice);
      });

      testWidgets('back returns to the line or card before and plays it again', (tester) async {
        final deps = await showLesson(tester, locale: Locale(language));
        final cubit = sessionOf(tester);
        final lines = cubit.state.lines;
        final back = find.byKey(const ValueKey('back'));
        expect(back, findsNothing, reason: 'nothing before the first line');
        await tapContinue(tester, l);
        expect(find.byTooltip(l.lessonBack), findsOneWidget);
        await tester.tap(back);
        await tester.pumpAndSettle();
        expect(cubit.state.line, 0);
        expect(find.text(lines.first.phrase.si), findsOneWidget);
        expect(deps.player.played.last, (lines.first.clip, 1.0));
        expect(back, findsNothing);

        while (cubit.state.stage == SessionStage.dialogue) {
          await tapContinue(tester, l);
        }
        await tester.tap(back);
        await tester.pumpAndSettle();
        expect((cubit.state.stage, cubit.state.line), (SessionStage.dialogue, lines.length - 1));
        expect(find.text(lines.last.phrase.si), findsOneWidget);
        expect(deps.player.played.last, (lines.last.clip, 1.0));
        expect(deps.progress.answers, isEmpty);
        expect(deps.progress.done, isEmpty);
      });

      testWidgets('a whole lesson, tapped through, ends with the streak and what was learned', (tester) async {
        final deps = await showLesson(tester, locale: Locale(language));
        final cubit = sessionOf(tester);
        while (cubit.state.stage != SessionStage.practice) {
          await tapContinue(tester, l);
        }
        Future<void> tapKey(String key) async {
          await tester.ensureVisible(find.byKey(ValueKey(key)));
          await tester.tap(find.byKey(ValueKey(key)));
          await tester.pump();
        }

        while (cubit.state.stage == SessionStage.practice) {
          final at = cubit.state.exercise;
          switch (cubit.state.current) {
            case final BuildSentence build:
              for (final tile in rightTiles(build)) {
                await tapKey('tile-$at-$tile');
              }
            case PickMeaning(:final answer) ||
                PickReply(:final answer) ||
                PickLetter(:final answer) ||
                ReadSign(:final answer):
              await tapKey('option-$at-$answer');
            case SayPhrase():
              throw StateError('speaking is off in this test');
          }
          await tapKey('check');
          await tester.pumpAndSettle();
          expect(cubit.state.right, isTrue);
          await tester.tap(
            find.descendant(of: find.byKey(ValueKey('verdict-$at')), matching: find.text(l.lessonContinue)),
          );
          await tester.pumpAndSettle();
        }
        expect(find.text(l.lessonDone), findsOneWidget);
        expect(find.text(l.lessonLearned(hello.phrases.length)), findsOneWidget);
        expect(find.text(l.lessonStreak(1)), findsOneWidget);
        expect(deps.progress.done, {'hello'});
        expect(deps.progress.answers.every((answer) => answer.$2 == Rating.good), isTrue);
        await tapContinue(tester, l);
        expect(find.text('home'), findsOneWidget);
      });

      testWidgets('a review with nothing due says so and goes back', (tester) async {
        final deps = SessionDeps(content: content);
        await showSession(tester, deps, '/review', (_) => const ReviewPage(), locale: Locale(language));
        await tester.pumpAndSettle();
        expect(find.text(l.reviewNothingDue), findsOneWidget);
        await tapContinue(tester, l);
        expect(find.text('home'), findsOneWidget);
      });

      testWidgets('a finished review says how many phrases it took', (tester) async {
        final deps = SessionDeps(content: content);
        final now = DateTime.now();
        for (final phrase in hello.phrases.take(3)) {
          deps.progress.due[phrase.id] = now.subtract(const Duration(hours: 1));
        }
        await showSession(tester, deps, '/review', (_) => const ReviewPage(), locale: Locale(language));
        await finishAll(sessionOf(tester));
        await tester.pumpAndSettle();
        expect(find.text(l.reviewDone), findsOneWidget);
        expect(find.text(l.reviewReviewed(3)), findsOneWidget);
      });
    });
  }

  group('report a mistake', () {
    final l = lookupAppLocalizations(const Locale('ta'));

    Future<void> toFirstCard(WidgetTester tester) async {
      final cubit = sessionOf(tester);
      while (cubit.state.stage == SessionStage.dialogue) {
        await cubit.next();
      }
      await tester.pumpAndSettle();
    }

    testWidgets('is hidden without an address', (tester) async {
      await showLesson(tester);
      await toFirstCard(tester);
      expect(find.byKey(const ValueKey('report')), findsNothing);
    });

    testWidgets('opens an email about the phrase, and says when no email app opened', (tester) async {
      final opened = <Uri>[];
      await showLesson(
        tester,
        reporter: MistakeReporter(
          to: 'reports@example.com',
          open: (email) async {
            opened.add(email);
            return false;
          },
        ),
      );
      await toFirstCard(tester);
      expect(find.text(l.lessonReport), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('report')));
      await tester.pumpAndSettle();
      expect(opened.single.queryParameters['subject'], 'Kiyo ${hello.phrases.first.id}');
      expect(opened.single.queryParameters['body'], startsWith(l.lessonReportPrompt));
      expect(find.text(l.lessonReportNoEmail), findsOneWidget);
    });
  });

  group('at double text size, in Tamil', () {
    final l = lookupAppLocalizations(const Locale('ta'));

    testWidgets('back is as tall as continue on the lines and the cards', (tester) async {
      await showLesson(tester, textScale: 2);
      final cubit = sessionOf(tester);
      Future<void> sameHeight(String where) async {
        final back = tester.getSize(find.byKey(const ValueKey('back')));
        final go = tester.getSize(find.widgetWithText(KiyoButton, l.lessonContinue));
        expect(back.height, moreOrLessEquals(go.height, epsilon: 0.5), reason: where);
        expect(back.height, greaterThan(KiyoButton.minHeight + KiyoButton.depth), reason: 'grows with the text');
        expect(tester.takeException(), isNull, reason: where);
      }

      await cubit.next();
      await tester.pumpAndSettle();
      await sameHeight('a line');
      while (cubit.state.stage == SessionStage.dialogue) {
        await cubit.next();
      }
      await tester.pumpAndSettle();
      await sameHeight('a card');
    });

    testWidgets('the dialogue, the cards and the end fit, with no word split', (tester) async {
      final deps = await showLesson(tester, id: 'about-me', textScale: 2);
      final today = DateTime.now();
      deps.progress.sessions.addAll([
        for (final days in [1, 2]) today.subtract(Duration(days: days)),
      ]);
      final cubit = sessionOf(tester);
      final aboutMe = cubit.state.lesson!;
      for (final line in cubit.state.lines) {
        expect(tester.takeException(), isNull, reason: line.phrase.id);
        expect(
          lineCount(tester, find.text(line.phrase.meaning.ta)),
          lessThanOrEqualTo(wordCount(line.phrase.meaning.ta)),
        );
        await cubit.next();
        await tester.pumpAndSettle();
      }
      for (final phrase in aboutMe.phrases) {
        expect(tester.takeException(), isNull, reason: phrase.id);
        expect(find.text(phrase.meaning.ta), findsOneWidget);
        expect(lineCount(tester, find.text(phrase.meaning.ta)), lessThanOrEqualTo(wordCount(phrase.meaning.ta)));
        await cubit.next();
        await tester.pumpAndSettle();
      }
      while (cubit.state.stage == SessionStage.practice) {
        await answer(cubit, right: true);
        await cubit.next();
      }
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text(l.lessonDone), findsOneWidget);
      expect(lineCount(tester, find.text(l.lessonLearned(aboutMe.phrases.length))), lessThanOrEqualTo(3));
      expect(lineCount(tester, find.text(l.lessonStreak(3))), 1, reason: 'the streak never wraps');
    });
  });

  testWidgets('with motion, the speaker talks as the clip plays and the rest idles', (tester) async {
    final deps = SessionDeps(content: content);
    await showSession(tester, deps, '/lesson/hello', (_) => const LessonPage(lessonId: 'hello'), still: false);
    final cubit = sessionOf(tester);
    final talk = cubit.state.talk!;
    expect(talk.speaker, hello.dialogue.first.speaker);
    for (var ms = 0; ms < talk.clip.ms; ms += 33) {
      deps.player.emit(Duration(milliseconds: ms));
      await tester.pump(const Duration(milliseconds: 33));
    }
    await deps.player.stop();
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    await cubit.next();
    await tester.pump(const Duration(milliseconds: 300));
    expect(cubit.state.talk!.speaker, hello.dialogue[1].speaker);
    await tester.pumpWidget(const SizedBox());
  });
}
