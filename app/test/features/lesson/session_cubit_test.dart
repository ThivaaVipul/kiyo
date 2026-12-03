import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/core/content/content.dart';
import 'package:kiyo/core/feedback/feedback.dart';
import 'package:kiyo/core/progress/progress_store.dart';
import 'package:kiyo/core/speech/speech_check.dart';
import 'package:kiyo/features/lesson/cubit/session_cubit.dart';
import 'package:kiyo/features/lesson/exercises.dart';

import '../../support/core_fakes.dart';
import '../../support/fakes.dart';
import '../../support/letters_fixture.dart';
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

  group('letters and signs', () {
    late AssetContentRepository letters;
    late LetterSet first;
    late Lesson hello;

    setUpAll(() async {
      letters = await lettersContent();
      first = await letters.letterSet(LettersFixture.first);
      hello = await letters.lesson('hello');
    });

    SessionCubit letterSet(String id) => SessionCubit.letters(
      setId: id,
      content: letters,
      progress: progress,
      player: player,
      feedback: feedback,
      now: () => today,
      seed: 1,
    );

    SessionCubit lessonAfterSets(String id) => SessionCubit.lesson(
      lessonId: id,
      content: letters,
      progress: progress,
      player: player,
      feedback: feedback,
      now: () => today,
      seed: 1,
    );

    SessionCubit reviewWithSigns() => SessionCubit.review(
      content: letters,
      progress: progress,
      player: player,
      feedback: feedback,
      now: () => today,
      seed: 1,
    );

    /// Answers right and continues until the question is a ReadSign.
    Future<ReadSign> toSign(SessionCubit cubit) async {
      await cubit.start();
      await skipToPractice(cubit);
      while (cubit.state.current is! ReadSign) {
        await answer(cubit, right: true);
        await cubit.next();
      }
      return cubit.state.current as ReadSign;
    }

    test('a set shows a card per letter, quietly, then practises its letters and words', () async {
      final cubit = letterSet(LettersFixture.first);
      await cubit.start();
      final state = cubit.state;
      expect((state.stage, state.letterSet, state.lesson), (SessionStage.cards, first, null));
      expect(state.host, hello.narrator);
      expect(state.cardCount, first.letters.length);
      for (final (i, letter) in first.letters.indexed) {
        expect((cubit.state.card, cubit.state.currentLetter), (i, letter));
        expect(cubit.state.talk, isNull);
        await cubit.next();
      }
      expect(player.played, isEmpty, reason: 'letters have no clips');
      expect(cubit.state.stage, SessionStage.practice);
      final questions = cubit.state.exercises;
      expect(questions, hasLength(first.letters.length + first.words.length));
      expect(questions.take(first.letters.length), everyElement(isA<PickLetter>()));
      expect(questions.skip(first.letters.length), everyElement(isA<ReadSign>()));
      // Two words of its own, and the later set's fill up their options.
      expect(questions.whereType<ReadSign>().map((read) => read.options.length), everyElement(optionCount));
      expect(cubit.state.steps, first.letters.length + questions.length);
      expect(cubit.state.stepsDone, first.letters.length);
      expect(cubit.state.learned, first.letters.length);
      await settle();
      expect(plays(Cue.tap), first.letters.length - 1, reason: 'a card turned');
      await cubit.close();
    });

    test('a card shows a word of the set that uses its letter, when one does', () async {
      final cubit = letterSet(LettersFixture.first);
      await cubit.start();
      expect(cubit.state.currentExample?.id, '${first.id}.matara');
      while (cubit.state.currentLetter.si != 'u') {
        await cubit.next();
      }
      expect(cubit.state.currentExample, isNull);
      await cubit.close();
    });

    test('back steps to the card before, never before the first, recording nothing', () async {
      final cubit = letterSet(LettersFixture.first);
      await cubit.start();
      expect(cubit.state.canGoBack, isFalse);
      final opened = cubit.state;
      cubit.back();
      expect(cubit.state, opened);
      await cubit.next();
      await cubit.next();
      final steps = cubit.state.stepsDone;
      expect(cubit.state.canGoBack, isTrue);
      cubit.back();
      expect((cubit.state.card, cubit.state.stepsDone), (1, steps - 1));
      expect(cubit.state.currentLetter, first.letters[1]);
      expect(progress.answers, isEmpty);
      expect(progress.done, isEmpty);
      await finishAll(cubit);
      expect(cubit.state.progress, 1);
      await cubit.close();
    });

    test('finishing marks the set done and gives its words cards rated by their practice, its letters none', () async {
      final cubit = letterSet(LettersFixture.first);
      await cubit.start();
      await skipToPractice(cubit);
      final words = LettersFixture.wordsOf(LettersFixture.first);
      // Missed every time, and missed once then right.
      final (twice, once) = (words[0], words[1]);
      while (cubit.state.stage == SessionStage.practice) {
        final question = cubit.state.current;
        final id = question.phrase.id;
        await answer(cubit, right: id != twice && (id != once || question.retry));
        await cubit.next();
      }
      expect(cubit.state.stage, SessionStage.done);
      expect(progress.done, {LettersFixture.first});
      DateTime dueAfter(Rating rating) => today.add(FakeProgressStore.waits[rating]!);
      expect(progress.due, {
        twice: dueAfter(Rating.again),
        once: dueAfter(Rating.hard),
        for (final id in words.skip(2)) id: dueAfter(Rating.good),
      });
      expect(progress.answers.where((answer) => answer.$1.contains('.letter-')), hasLength(first.letters.length));
      expect(progress.sessions, [today]);
      expect((cubit.state.streakBefore, cubit.state.streak), (0, 1));
      expect((cubit.state.learned, cubit.state.progress), (first.letters.length, 1));
      await cubit.close();
    });

    test('a later set takes wrong options from the sets before it too', () async {
      final cubit = letterSet(LettersFixture.second);
      await cubit.start();
      final earlier = {for (final letter in first.letters) letter.en};
      final offered = cubit.state.exercises.whereType<PickLetter>().expand((pick) => pick.options);
      expect(offered.map((option) => option.en).where(earlier.contains), isNotEmpty);
      await cubit.close();
    });

    test("fails quietly for a set that isn't there", () async {
      final cubit = letterSet('letters-0');
      await cubit.start();
      expect(cubit.state.stage, SessionStage.failed);
      await cubit.close();
    });

    testWidgets('a sign is not said before it is read, and is said back once read right', (tester) async {
      final cubit = letterSet(LettersFixture.first);
      final read = await toSign(cubit);
      expect(cubit.state.talk, isNull);
      cubit.play();
      expect(player.played, isEmpty, reason: 'not before it is read');
      await answer(cubit, right: true);
      await tester.pump(SessionCubit.sayBackAfter - const Duration(milliseconds: 1));
      expect(player.played, isEmpty, reason: 'not over the right cue');
      await tester.pump(const Duration(milliseconds: 1));
      expect(player.played, [(read.clip, 1.0)]);
      expect(cubit.state.talk!.speaker, read.speaker);
      await tester.pump(const Duration(seconds: 3));
      expect(player.played, hasLength(1), reason: 'once');
      cubit.play(slowly: true);
      expect(player.played.last, (read.clip, SessionCubit.slow));
      await cubit.close();
    });

    testWidgets('a sign read wrong is not said back', (tester) async {
      final cubit = letterSet(LettersFixture.first);
      await toSign(cubit);
      await answer(cubit, right: false);
      await tester.pump(SessionCubit.sayBackAfter * 2);
      expect(player.played, isEmpty);
      await cubit.close();
    });

    test('a review asks a due sign word as a ReadSign and rates it', () async {
      final word = first.words[0];
      progress.due[hello.phrases[0].id] = today.subtract(const Duration(hours: 2));
      progress.due[word.id] = today.subtract(const Duration(hours: 1));
      final cubit = reviewWithSigns();
      await cubit.start();
      expect(cubit.state.stage, SessionStage.practice);
      expect(cubit.state.exercises.map((question) => question.phrase.id), [hello.phrases[0].id, word.id]);
      expect(cubit.state.exercises.last, isA<ReadSign>().having((read) => read.sign?.word, 'board', word.id));
      expect((cubit.state.exercises.last as ReadSign).options, hasLength(optionCount));
      await finishAll(cubit);
      expect(cubit.state.stage, SessionStage.done);
      expect(progress.answers, [(hello.phrases[0].id, Rating.good), (word.id, Rating.good)]);
      expect(progress.due[word.id], today.add(FakeProgressStore.waits[Rating.good]!));
      await cubit.close();
    });

    test('a review of sign words alone opens quietly on the first, hosted by the narrator', () async {
      for (final (i, word) in first.words.indexed) {
        progress.due[word.id] = today.subtract(Duration(hours: 1 + i));
      }
      final cubit = reviewWithSigns();
      await cubit.start();
      expect(cubit.state.stage, SessionStage.practice);
      expect(cubit.state.exercises, everyElement(isA<ReadSign>()));
      expect(cubit.state.exercises.map((question) => question.phrase), first.words.reversed);
      expect((cubit.state.host, cubit.state.talk), (hello.narrator, null));
      expect(player.played, isEmpty);
      await cubit.close();
    });

    test('a lesson after a finished set reads two of its words and rates them', () async {
      final words = LettersFixture.wordsOf(LettersFixture.first);
      await progress.completeLesson(LettersFixture.first, words, today.subtract(const Duration(days: 3)));
      final cubit = lessonAfterSets('about-me');
      await cubit.start();
      final reads = cubit.state.exercises.whereType<ReadSign>().toList();
      expect(reads, hasLength(lessonSigns));
      expect(reads.map((read) => read.phrase.id), everyElement(isIn(words)));
      expect(reads.map((read) => read.options.length), everyElement(optionCount));
      await finishAll(cubit);
      for (final read in reads) {
        expect(progress.answers, contains((read.phrase.id, Rating.good)));
        expect(progress.due[read.phrase.id], today.add(FakeProgressStore.waits[Rating.good]!));
      }
      expect(progress.done, {LettersFixture.first, 'about-me'});
      expect(cubit.state.learned, cubit.state.lesson!.phrases.length);
      await cubit.close();
    });

    test('a lesson before any set is finished reads no signs', () async {
      final cubit = lessonAfterSets('about-me');
      await cubit.start();
      expect(cubit.state.exercises.whereType<ReadSign>(), isEmpty);
      await cubit.close();
    });
  });

  group('speak and check', () {
    SessionCubit spoken(SpeechCheck? speech, {String id = 'hello', int seed = 1}) => SessionCubit.lesson(
      lessonId: id,
      content: content,
      progress: progress,
      player: player,
      feedback: feedback,
      speech: speech,
      now: () => today,
      seed: seed,
    );

    // Answers right until the question is a Say question.
    Future<SayPhrase> reachSay(SessionCubit cubit) async {
      await skipToPractice(cubit);
      while (cubit.state.current is! SayPhrase) {
        await answer(cubit, right: true);
        await cubit.next();
      }
      return cubit.state.current as SayPhrase;
    }

    int saysAfter(SessionState state) => state.exercises.skip(state.exercise + 1).whereType<SayPhrase>().length;

    test('asks no Say question unless the check is offered', () async {
      for (final speech in [FakeSpeechCheck(offer: false), null]) {
        final cubit = spoken(speech);
        await cubit.start();
        expect(cubit.state.exercises.whereType<SayPhrase>(), isEmpty);
        await cubit.close();
      }
    });

    test('asks them when it is, knowing whether the microphone is allowed yet', () async {
      for (final allow in [true, false]) {
        final cubit = spoken(FakeSpeechCheck(allow: allow));
        await cubit.start();
        expect(cubit.state.exercises.whereType<SayPhrase>(), isNotEmpty);
        expect(cubit.state.micAllowed, allow);
        await cubit.close();
      }
    });

    test('a right try rates the phrase good and gives the verdict', () async {
      final speech = FakeSpeechCheck(allow: false);
      final cubit = spoken(speech);
      await cubit.start();
      final say = await reachSay(cubit);
      // Played as the question came up, so the learner hears it first.
      expect(player.played.last.$1, say.clip);
      speech.hearings.add(Heard(['?', say.phrase.si]));
      final done = cubit.state.stepsDone;
      final rights = plays(Cue.right);
      await cubit.speak();
      await settle();
      expect(cubit.state.right, isTrue);
      expect(cubit.state.listening, isFalse);
      expect(cubit.state.micAllowed, isTrue);
      expect(cubit.state.stepsDone, done + 1);
      expect(progress.answers.last, (say.phrase.id, Rating.good));
      expect(plays(Cue.right), rights + 1);
      await cubit.close();
    });

    test('a miss asks again; the third ends the question unrated, and it never comes back', () async {
      final speech = FakeSpeechCheck(
        hearings: [
          for (var i = 0; i < 3; i++) const Heard(['x']),
        ],
      );
      final cubit = spoken(speech);
      await cubit.start();
      await reachSay(cubit);
      final count = cubit.state.exercises.length;
      final answers = progress.answers.length;
      final wrongs = plays(Cue.wrong);
      for (var tries = 1; tries < SessionCubit.sayTries; tries++) {
        await cubit.speak();
        expect(cubit.state.hint, SayHint.again);
        expect(cubit.state.tries, tries);
        expect(cubit.state.right, isNull);
      }
      await cubit.speak();
      await settle();
      expect(cubit.state.right, isFalse);
      expect(cubit.state.hint, isNull);
      expect(cubit.state.exercises, hasLength(count));
      expect(progress.answers, hasLength(answers));
      expect(plays(Cue.wrong), wrongs + 1);
      await cubit.next();
      expect(cubit.state.tries, 0);
      await cubit.close();
    });

    test('hearing nothing is not a try', () async {
      final cubit = spoken(FakeSpeechCheck(allow: false, hearings: [const HeardNothing()]));
      await cubit.start();
      await reachSay(cubit);
      await cubit.speak();
      expect(cubit.state.hint, SayHint.nothing);
      expect(cubit.state.tries, 0);
      expect(cubit.state.right, isNull);
      expect(cubit.state.listening, isFalse);
      expect(cubit.state.micAllowed, isTrue);
      await cubit.close();
    });

    test('a tap while listening stops and judges what was heard, and nothing plays meanwhile', () async {
      final speech = FakeSpeechCheck(hold: true);
      final cubit = spoken(speech);
      await cubit.start();
      final say = await reachSay(cubit);
      speech.hearings.add(Heard([say.phrase.si]));
      final listening = cubit.speak();
      await settle();
      expect(cubit.state.listening, isTrue);
      expect(cubit.state.talk, isNull);
      expect(cubit.level.value, FakeSpeechCheck.level);
      final played = player.played.length;
      cubit.play();
      expect(player.played, hasLength(played));
      await cubit.speak();
      await listening;
      expect(speech.stops, 1);
      expect(cubit.state.right, isTrue);
      expect(cubit.level.value, 0);
      await cubit.close();
    });

    test('no connection passes the Say questions left, unrated, and the progress still fills', () async {
      final speech = FakeSpeechCheck(hearings: [const SpeechOffline()]);
      final cubit = spoken(speech);
      await cubit.start();
      final say = await reachSay(cubit);
      final steps = cubit.state.steps;
      final left = saysAfter(cubit.state);
      final answers = progress.answers.length;
      await cubit.speak();
      expect(cubit.state.speakEnd, SpeakEnd.offline);
      expect(cubit.state.steps, steps - left);
      expect(speech.turnedOff, isFalse);
      expect(progress.answers, hasLength(answers));
      while (cubit.state.stage == SessionStage.practice) {
        expect(cubit.state.current, isNot(isA<SayPhrase>()));
        await answer(cubit, right: true);
        await cubit.next();
      }
      expect(cubit.state.stage, SessionStage.done);
      expect(cubit.state.progress, 1);
      expect(progress.answers.where((answer) => answer.$1 == say.phrase.id), hasLength(1), reason: 'its pick only');
      await cubit.close();
    });

    test('a refused microphone, or no recognizer for Sinhala, turns speaking off', () async {
      for (final refusal in [const SpeechDenied(), const SpeechUnavailable()]) {
        final speech = FakeSpeechCheck(allow: false, hearings: [refusal]);
        final cubit = spoken(speech);
        await cubit.start();
        await reachSay(cubit);
        await cubit.speak();
        expect(speech.turnedOff, isTrue);
        expect(cubit.state.speakEnd, SpeakEnd.off);
        expect(cubit.state.stage == SessionStage.done || cubit.state.current is! SayPhrase, isTrue);
        await cubit.close();
      }
    });

    test("can't speak now passes the Say questions left, cancelling a try under way", () async {
      final speech = FakeSpeechCheck(hold: true);
      final cubit = spoken(speech);
      await cubit.start();
      await reachSay(cubit);
      final at = cubit.state.exercise;
      final answers = progress.answers.length;
      final listening = cubit.speak();
      await settle();
      await cubit.skipSpeaking();
      await listening;
      expect(speech.cancels, 1);
      expect(cubit.state.speakEnd, SpeakEnd.skipped);
      expect(cubit.state.listening, isFalse);
      expect(cubit.state.exercise, greaterThan(at));
      expect(progress.answers, hasLength(answers));
      await cubit.close();
    });

    test('Say questions never lower the first rating of the phrases they ask', () async {
      final speech = FakeSpeechCheck(
        hearings: [
          for (var i = 0; i < 2 * SessionCubit.sayTries; i++) const Heard(['x']),
        ],
      );
      final cubit = spoken(speech);
      await cubit.start();
      await skipToPractice(cubit);
      final said = cubit.state.exercises.whereType<SayPhrase>().map((say) => say.phrase.id).toList();
      expect(said, isNotEmpty);
      while (cubit.state.stage == SessionStage.practice) {
        if (cubit.state.current is SayPhrase) {
          while (cubit.state.right == null) {
            await cubit.speak();
          }
        } else {
          await answer(cubit, right: true);
        }
        await cubit.next();
      }
      for (final id in said) {
        expect(progress.due[id], today.add(FakeProgressStore.waits[Rating.good]!), reason: id);
      }
      await cubit.close();
    });
  });
}
