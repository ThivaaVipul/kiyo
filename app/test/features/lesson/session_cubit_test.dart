import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/core/content/content.dart';
import 'package:kiyo/core/feedback/feedback.dart';
import 'package:kiyo/core/progress/progress_store.dart';
import 'package:kiyo/features/lesson/cubit/session_cubit.dart';
import 'package:kiyo/features/lesson/exercises.dart';

import '../../support/core_fakes.dart';
import '../../support/fakes.dart';
import 'session_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final content = AssetContentRepository();
  final today = DateTime(2026, 12, 2, 9);
  late FakeProgressStore progress;
  late FakeClipPlayer player;
  late List<FakeSound> sounds;
  late FeedbackPlayer feedback;

  // Read ahead, so a session started on fake time below never waits on the asset bundle.
  setUpAll(() async {
    final course = await content.course();
    for (final entry in course.lessons) {
      await content.lesson(entry.id);
    }
  });

  setUp(() {
    progress = FakeProgressStore();
    player = FakeClipPlayer();
    sounds = [];
    feedback = FeedbackPlayer(
      settings: FakeSettingsStore(vibration: false),
      newSound: () {
        final sound = FakeSound();
        sounds.add(sound);
        return sound;
      },
    );
  });

  int plays(Cue cue) => sounds.where((sound) => sound.asset == cue.asset).fold(0, (sum, sound) => sum + sound.plays);

  // Lets the cues, which play without being awaited, sound.
  Future<void> settle() => Future<void>.delayed(Duration.zero);

  SessionCubit lesson(String id, {int seed = 1}) => SessionCubit.lesson(
    lessonId: id,
    content: content,
    progress: progress,
    player: player,
    feedback: feedback,
    now: () => today,
    seed: seed,
  );

  SessionCubit review({int seed = 1}) => SessionCubit.review(
    content: content,
    progress: progress,
    player: player,
    feedback: feedback,
    now: () => today,
    seed: seed,
  );

  group('a lesson', () {
    test('says each line in its speaker\'s voice, then each card in the narrator\'s', () async {
      final cubit = lesson('hello');
      await cubit.start();
      final state = cubit.state;
      final hello = state.lesson!;
      expect(state.stage, SessionStage.dialogue);
      expect(state.lines.map((line) => line.phrase.id), [for (final line in hello.dialogue) line.phrase]);
      for (final (i, line) in state.lines.indexed) {
        expect(cubit.state.line, i);
        expect(player.played.last, (line.phrase.clips[line.speaker.voice], 1.0));
        expect(cubit.state.talk!.speaker, line.speaker.id);
        await cubit.next();
      }
      final narrator = hello.cast[hello.narrator]!;
      for (final (i, phrase) in hello.phrases.indexed) {
        expect(cubit.state.stage, SessionStage.cards);
        expect(cubit.state.card, i);
        expect(player.played.last, (phrase.clips[narrator.voice], 1.0));
        expect(cubit.state.talk!.speaker, hello.narrator);
        await cubit.next();
      }
      expect(cubit.state.stage, SessionStage.practice);
      expect(player.played.last.$1, cubit.state.current.clip);
      await settle();
      expect(plays(Cue.tap), hello.phrases.length - 1, reason: 'a card turned');
      await cubit.close();
    });

    test('plays again on request, slowly at 0.75, and each play is a new take', () async {
      final cubit = lesson('hello');
      await cubit.start();
      final take = cubit.state.talk!.take;
      cubit.play(slowly: true);
      expect(player.played.last, (cubit.state.currentLine.clip, SessionCubit.slow));
      cubit.play();
      expect(player.played.last, (cubit.state.currentLine.clip, 1.0));
      expect(cubit.state.talk!.take, take + 2);
      await cubit.close();
    });

    test('rates every right first answer good, then marks the lesson done and the day', () async {
      final cubit = lesson('hello');
      await cubit.start();
      await skipToPractice(cubit);
      final questions = cubit.state.exercises;
      final seen = <double>[cubit.state.progress];
      for (var i = 0; i < questions.length; i++) {
        await answer(cubit, right: true);
        expect(cubit.state.right, isTrue);
        seen.add(cubit.state.progress);
        await cubit.next();
      }
      final done = cubit.state;
      expect(done.stage, SessionStage.done);
      expect(progress.answers, [for (final question in questions) (question.phrase.id, Rating.good)]);
      expect(progress.done, {'hello'});
      // Every phrase right first time: each first card is rated good.
      for (final phrase in done.lesson!.phrases) {
        expect(progress.due[phrase.id], today.add(FakeProgressStore.waits[Rating.good]!), reason: phrase.id);
      }
      expect(progress.sessions, [today]);
      expect((done.streakBefore, done.streak), (0, 1));
      expect(done.learned, done.lesson!.phrases.length);
      expect(done.progress, 1);
      expect(seen, orderedEquals([...seen]..sort()));
      await settle();
      expect(plays(Cue.right), questions.length);
      expect(plays(Cue.wrong), 0);
      expect(plays(Cue.done), 1);
      await cubit.close();
    });

    test('a miss rates again and comes back once at the end, where right rates hard', () async {
      final cubit = lesson('hello');
      await cubit.start();
      await skipToPractice(cubit);
      final first = cubit.state.current;
      final count = cubit.state.exercises.length;
      final before = cubit.state.stepsDone;
      await answer(cubit, right: false);
      expect(cubit.state.right, isFalse);
      expect(progress.answers.single, (first.phrase.id, Rating.again));
      expect(cubit.state.stepsDone, before, reason: 'a miss doesn\'t move the bar');
      expect(cubit.state.exercises, hasLength(count + 1));
      expect(cubit.state.exercises.last.retry, isTrue);
      expect(cubit.state.exercises.last.phrase, first.phrase);
      await cubit.next();
      while (!cubit.state.current.retry) {
        await answer(cubit, right: true);
        await cubit.next();
      }
      await answer(cubit, right: true);
      expect(progress.answers.last, (first.phrase.id, Rating.hard));
      await cubit.next();
      expect(cubit.state.stage, SessionStage.done);
      expect(cubit.state.exercises, hasLength(count + 1));
      expect(cubit.state.progress, 1);
      await settle();
      expect(plays(Cue.wrong), 1);
      await cubit.close();
    });

    test('gives each phrase its first card by how its practice ended', () async {
      final cubit = lesson('hello');
      await cubit.start();
      await skipToPractice(cubit);
      final questions = cubit.state.exercises;
      // Missed every time, and missed once then right, each phrase across all its questions.
      final twice = questions.first.phrase.id;
      final once = questions.firstWhere((question) => question.phrase.id != twice).phrase.id;
      while (cubit.state.stage == SessionStage.practice) {
        final question = cubit.state.current;
        final id = question.phrase.id;
        await answer(cubit, right: id != twice && (id != once || question.retry));
        await cubit.next();
      }
      expect(cubit.state.stage, SessionStage.done);
      DateTime dueAfter(Rating rating) => today.add(FakeProgressStore.waits[rating]!);
      for (final phrase in cubit.state.lesson!.phrases) {
        final rating = phrase.id == twice
            ? Rating.again
            : phrase.id == once
            ? Rating.hard
            : Rating.good;
        expect(progress.due[phrase.id], dueAfter(rating), reason: phrase.id);
      }
      await cubit.close();
    });

    test('a question missed twice rates again twice and is let go', () async {
      final cubit = lesson('numbers');
      await cubit.start();
      await skipToPractice(cubit);
      final first = cubit.state.current;
      final count = cubit.state.exercises.length;
      await answer(cubit, right: false);
      await cubit.next();
      while (!cubit.state.current.retry) {
        await answer(cubit, right: true);
        await cubit.next();
      }
      await answer(cubit, right: false);
      expect(cubit.state.exercises, hasLength(count + 1));
      expect(progress.answers.where((answer) => answer.$1 == first.phrase.id).map((answer) => answer.$2), [
        Rating.again,
        Rating.again,
      ]);
      await cubit.next();
      expect(cubit.state.stage, SessionStage.done);
      expect(cubit.state.progress, 1);
      await cubit.close();
    });

    test('checks only an answer it has, and only once', () async {
      final cubit = lesson('hello');
      await cubit.start();
      await skipToPractice(cubit);
      await cubit.check();
      expect(cubit.state.right, isNull);
      expect(progress.answers, isEmpty);
      await answer(cubit, right: true);
      await cubit.check();
      expect(progress.answers, hasLength(1));
      await cubit.close();
    });

    test('builds a sentence tile by tile and takes a tile back', () async {
      final cubit = lesson('about-me');
      await cubit.start();
      await skipToPractice(cubit);
      while (cubit.state.current is! BuildSentence) {
        await answer(cubit, right: true);
        await cubit.next();
      }
      final build = cubit.state.current as BuildSentence;
      cubit.place(0);
      cubit.place(0);
      cubit.place(1);
      expect(cubit.state.placed, [0, 1]);
      cubit.remove(0);
      expect(cubit.state.placed, [1]);
      expect(cubit.state.answered, build.tiles.length == 1);
      await cubit.close();
    });

    test('counts up the streak from yesterday\'s', () async {
      progress.sessions.add(today.subtract(const Duration(days: 1)));
      final cubit = lesson('numbers');
      await cubit.start();
      await finishAll(cubit);
      expect((cubit.state.streakBefore, cubit.state.streak), (1, 2));
      await cubit.close();
    });

    test('back steps to the line or card before and says it again, recording nothing', () async {
      final cubit = lesson('hello');
      await cubit.start();
      final lines = cubit.state.lines;
      final hello = cubit.state.lesson!;
      final narrator = hello.cast[hello.narrator]!.voice;
      expect(cubit.state.canGoBack, isFalse, reason: 'nothing before the first line');
      final first = cubit.state;
      cubit.back();
      expect(cubit.state, first);
      expect(player.played, hasLength(1));

      await cubit.next();
      await cubit.next();
      final steps = cubit.state.stepsDone;
      cubit.back();
      expect((cubit.state.line, cubit.state.stepsDone), (1, steps - 1));
      expect(player.played.last, (lines[1].clip, 1.0));
      expect(cubit.state.talk!.speaker, lines[1].speaker.id);

      while (cubit.state.stage == SessionStage.dialogue) {
        await cubit.next();
      }
      expect(cubit.state.card, 0);
      expect(cubit.state.canGoBack, isTrue);
      cubit.back();
      expect((cubit.state.stage, cubit.state.line), (SessionStage.dialogue, lines.length - 1));
      expect(player.played.last, (lines.last.clip, 1.0));
      await cubit.next();
      await cubit.next();
      cubit.back();
      expect((cubit.state.stage, cubit.state.card), (SessionStage.cards, 0));
      expect(player.played.last, (hello.phrases.first.clips[narrator], 1.0));

      expect(progress.answers, isEmpty);
      expect(progress.done, isEmpty);
      expect(progress.due, isEmpty);
      expect(progress.sessions, isEmpty);
      // Going back and on again still ends with the bar full.
      await finishAll(cubit);
      expect(cubit.state.progress, 1);
      await cubit.close();
    });

    test('back has no way into practice or out of it, and none after done', () async {
      final cubit = lesson('numbers');
      await cubit.start();
      await skipToPractice(cubit);
      expect(cubit.state.canGoBack, isFalse);
      final asked = cubit.state;
      cubit.back();
      expect(cubit.state, asked);
      await answer(cubit, right: true);
      final answered = cubit.state;
      cubit.back();
      expect(cubit.state, answered);
      await finishAll(cubit);
      final done = cubit.state;
      cubit.back();
      expect(done.canGoBack, isFalse);
      expect(cubit.state, done);
      await cubit.close();
    });

    test('fails quietly for a lesson that isn\'t there', () async {
      final cubit = lesson('nowhere');
      await cubit.start();
      expect(cubit.state.stage, SessionStage.failed);
      expect(player.played, isEmpty);
      await cubit.close();
    });

    test('stops the voice when it closes', () async {
      final cubit = lesson('hello');
      final stopped = player.playing.firstWhere((on) => !on);
      await cubit.start();
      await cubit.close();
      expect(await stopped, isFalse);
    });
  });

  group('a sentence built right', () {
    // These run on fake time, so the say-back timer fires as the tests pump.
    Future<BuildSentence> toBuild(SessionCubit cubit) async {
      await cubit.start();
      await skipToPractice(cubit);
      while (cubit.state.current is! BuildSentence) {
        await answer(cubit, right: true);
        await cubit.next();
      }
      return cubit.state.current as BuildSentence;
    }

    testWidgets('is said back once, after the right cue', (tester) async {
      final cubit = lesson('about-me');
      final build = await toBuild(cubit);
      final heard = player.played.length;
      await answer(cubit, right: true);
      await tester.pump(SessionCubit.sayBackAfter - const Duration(milliseconds: 1));
      expect(player.played, hasLength(heard), reason: 'not over the right cue');
      await tester.pump(const Duration(milliseconds: 1));
      expect(player.played, hasLength(heard + 1));
      expect(player.played.last, (build.clip, 1.0));
      expect(cubit.state.talk!.speaker, build.speaker);
      await tester.pump(const Duration(seconds: 3));
      expect(player.played, hasLength(heard + 1), reason: 'once');
      await cubit.close();
    });

    testWidgets('is not said back after a wrong one', (tester) async {
      final cubit = lesson('about-me');
      await toBuild(cubit);
      final heard = player.played.length;
      await answer(cubit, right: false);
      await tester.pump(SessionCubit.sayBackAfter * 2);
      expect(player.played, hasLength(heard));
      await cubit.close();
    });

    testWidgets('is not said back once the learner moves on', (tester) async {
      final cubit = lesson('about-me');
      await toBuild(cubit);
      await answer(cubit, right: true);
      await tester.pump(SessionCubit.sayBackAfter ~/ 2);
      await cubit.next();
      final heard = player.played.length;
      await tester.pump(SessionCubit.sayBackAfter * 2);
      expect(player.played, hasLength(heard));
      await cubit.close();
    });

    testWidgets('is not said back again after the learner played it', (tester) async {
      final cubit = lesson('about-me');
      await toBuild(cubit);
      await answer(cubit, right: true);
      cubit.play();
      final heard = player.played.length;
      await tester.pump(SessionCubit.sayBackAfter * 2);
      expect(player.played, hasLength(heard));
      await cubit.close();
    });

    testWidgets('is not said back after the session closes', (tester) async {
      final cubit = lesson('about-me');
      await toBuild(cubit);
      await answer(cubit, right: true);
      final heard = player.played.length;
      await cubit.close();
      await tester.pump(SessionCubit.sayBackAfter * 2);
      expect(player.played, hasLength(heard));
    });

    testWidgets('is the only right answer said back: picks and replies are not', (tester) async {
      final cubit = lesson('about-me');
      await cubit.start();
      await skipToPractice(cubit);
      final kinds = <Type>{};
      while (cubit.state.stage == SessionStage.practice) {
        final question = cubit.state.current;
        kinds.add(question.runtimeType);
        final heard = player.played.length;
        await answer(cubit, right: true);
        await tester.pump(SessionCubit.sayBackAfter * 2);
        expect(player.played.length - heard, question is BuildSentence ? 1 : 0, reason: '${question.runtimeType}');
        await cubit.next();
      }
      expect(kinds, {PickMeaning, BuildSentence, PickReply});
      await cubit.close();
    });
  });

  group('a review', () {
    Future<List<Phrase>> makeDue(int count) async {
      final course = await content.course();
      final phrases = [
        for (final entry in course.lessons) ...(await content.lesson(entry.id)).phrases,
      ].take(count).toList();
      for (final (i, phrase) in phrases.indexed) {
        progress.due[phrase.id] = today.subtract(Duration(hours: 1 + i));
      }
      return phrases;
    }

    test('practises the due phrases, most overdue first, then records the session', () async {
      final due = await makeDue(5);
      final cubit = review();
      await cubit.start();
      expect(cubit.state.stage, SessionStage.practice);
      expect(cubit.state.review, isTrue);
      expect(cubit.state.exercises.map((question) => question.phrase.id), due.reversed.map((phrase) => phrase.id));
      expect(cubit.state.exercises.every((question) => question is! PickReply), isTrue);
      await finishAll(cubit);
      expect(cubit.state.stage, SessionStage.done);
      expect(cubit.state.learned, 5);
      expect(progress.answers.map((answer) => answer.$2).toSet(), {Rating.good});
      expect(progress.done, isEmpty, reason: 'no lesson was taught');
      expect(progress.sessions, [today]);
      await cubit.close();
    });

    test('takes on at most twenty', () async {
      await makeDue(30);
      final cubit = review();
      await cubit.start();
      expect(cubit.state.exercises, hasLength(SessionCubit.reviewLimit));
      await cubit.close();
    });

    test('says when nothing is due', () async {
      final cubit = review();
      await cubit.start();
      expect(cubit.state.stage, SessionStage.empty);
      expect(progress.sessions, isEmpty);
      await cubit.close();
    });
  });
}
