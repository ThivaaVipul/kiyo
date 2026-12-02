import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/core/content/content.dart';
import 'package:kiyo/features/lesson/exercises.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final content = AssetContentRepository();
  late List<Lesson> course;
  final punctuationEnd = RegExp(r'\p{P}$', unicode: true);

  setUpAll(() async {
    final index = await content.course();
    course = [for (final entry in index.lessons) await content.lesson(entry.id)];
  });

  List<Exercise> practiceOf(int i, {int seed = 1}) =>
      lessonPractice(course[i], earlier: course.sublist(0, i), random: Random(seed));

  Map<String, Phrase> knownUpTo(int i) => {
    for (final lesson in course.take(i + 1))
      for (final phrase in lesson.phrases) phrase.id: phrase,
  };

  group('a lesson', () {
    test('gets a listen and pick for every phrase it teaches, topped up to about ten', () {
      for (final (i, lesson) in course.indexed) {
        for (final seed in [1, 2, 3]) {
          final practice = practiceOf(i, seed: seed);
          final picks = practice.whereType<PickMeaning>().toList();
          expect(picks.map((pick) => pick.phrase.id).toList()..sort(), [for (final p in lesson.phrases) p.id]..sort());
          final extras = practice.where((question) => question is! PickMeaning).length;
          final builds = lesson.phrases.where((phrase) => sentenceWords(phrase.si).length > 1).length;
          final wanted = max(practiceMix, practiceTarget - lesson.phrases.length);
          // A build always comes out, so only a lesson short of both kinds mixes in fewer.
          expect(extras, inInclusiveRange(min(wanted, builds), wanted), reason: lesson.id);
          expect(practice.length, lessThanOrEqualTo(practiceTarget + practiceMix), reason: lesson.id);
          expect(practice.every((question) => !question.retry), isTrue);
        }
      }
    });

    test('mixes build and reply questions in turns while it has both', () {
      final practice = practiceOf(0);
      expect(practice.whereType<BuildSentence>(), hasLength(1));
      expect(practice.whereType<PickReply>(), hasLength(1));
      // Numbers are single words and ask nothing: their practice is all picks.
      final at = course.indexWhere((lesson) => lesson.id == 'numbers');
      final numbers = practiceOf(at);
      expect(numbers.every((question) => question is PickMeaning), isTrue);
      expect(numbers, hasLength(course[at].phrases.length));
    });

    test('opens with a pick, and asks nothing before the pick of a phrase it draws on', () {
      for (final i in course.indexed.map((entry) => entry.$1)) {
        for (var seed = 1; seed <= 40; seed++) {
          final practice = practiceOf(i, seed: seed);
          expect(practice.first, isA<PickMeaning>());
          for (final (j, question) in practice.indexed) {
            if (question is PickMeaning) continue;
            for (final (k, pick) in practice.indexed) {
              if (pick is PickMeaning && question.uses(pick.phrase.id)) expect(k, lessThan(j), reason: 'seed $seed');
            }
          }
        }
      }
    });

    test('is the same for the same seed and shuffled by another', () {
      for (final i in course.indexed.map((entry) => entry.$1)) {
        expect(practiceOf(i, seed: 7), practiceOf(i, seed: 7));
      }
      final orders = {
        for (final seed in [1, 2, 3, 4]) practiceOf(0, seed: seed).map((q) => q.phrase.id).join(' '),
      };
      expect(orders.length, greaterThan(1));
    });
  });

  group('listen and pick', () {
    test('offers the meaning and three distinct distractors from this and earlier lessons', () {
      for (final (i, lesson) in course.indexed) {
        final allowed = knownUpTo(i).values.map((phrase) => phrase.meaning).toSet();
        for (final seed in [1, 2]) {
          for (final pick in practiceOf(i, seed: seed).whereType<PickMeaning>()) {
            expect(pick.options, hasLength(optionCount), reason: pick.phrase.id);
            expect(pick.options[pick.answer], pick.phrase.meaning);
            expect(pick.options.map((option) => option.ta).toSet(), hasLength(optionCount));
            expect(pick.options.map((option) => option.en.toLowerCase()).toSet(), hasLength(optionCount));
            expect(allowed.containsAll(pick.options), isTrue, reason: '${lesson.id}: only this and earlier lessons');
          }
        }
      }
    });

    test('mixes an earlier lesson into the distractors once there is one', () {
      final money = course.indexWhere((lesson) => lesson.id == 'money');
      final own = course[money].phrases.map((phrase) => phrase.meaning).toSet();
      for (final pick in practiceOf(money).whereType<PickMeaning>()) {
        expect(pick.options.where((option) => !own.contains(option)), isNotEmpty, reason: pick.phrase.id);
      }
    });

    test('is said in the voice the phrase had in the dialogue, else the narrator\'s', () {
      for (final (i, lesson) in course.indexed) {
        for (final pick in practiceOf(i).whereType<PickMeaning>()) {
          final saidBy = [
            for (final line in lesson.dialogue)
              if (line.phrase == pick.phrase.id && pick.phrase.clips.containsKey(lesson.cast[line.speaker]!.voice))
                line.speaker,
          ];
          expect(pick.speaker, saidBy.isEmpty ? lesson.narrator : saidBy.first, reason: pick.phrase.id);
          expect(pick.clip, pick.phrase.clips[lesson.cast[pick.speaker]!.voice]);
        }
      }
    });
  });

  group('build the sentence', () {
    test('drops trailing punctuation from the words', () {
      expect(sentenceWords('one, two?  three!'), ['one', 'two', 'three']);
      expect(sentenceWords(' ? '), isEmpty);
      final gannam = course.expand((lesson) => lesson.phrases).firstWhere((phrase) => phrase.si.contains(','));
      final words = sentenceWords(gannam.si);
      expect(words, hasLength(gannam.si.split(' ').length));
      expect(words.any(punctuationEnd.hasMatch), isFalse);
    });

    test('comes only for phrases of two or more words, tiles shuffled out of order', () {
      for (final i in course.indexed.map((entry) => entry.$1)) {
        for (final seed in [1, 2, 3, 4, 5]) {
          for (final build in practiceOf(i, seed: seed).whereType<BuildSentence>()) {
            final words = sentenceWords(build.phrase.si);
            expect(words.length, greaterThan(1));
            expect(build.words, words);
            expect(build.tiles.map((tile) => tile.si).toList()..sort(), [...words]..sort());
            expect(build.isRight([for (var t = 0; t < build.tiles.length; t++) t]), isFalse, reason: 'shuffled');
            final inOrder = <int>[];
            for (final word in build.words) {
              inOrder.add(
                [
                  for (var t = 0; t < build.tiles.length; t++) t,
                ].firstWhere((t) => build.tiles[t].si == word && !inOrder.contains(t)),
              );
            }
            expect(build.isRight(inOrder), isTrue);
            expect(build.isRight(inOrder.sublist(1)), isFalse);
          }
        }
      }
    });

    test('gives each tile its word in Tamil and English letters', () {
      final aboutMe = course.indexWhere((lesson) => lesson.id == 'about-me');
      final build = [
        for (final seed in [1, 2, 3, 4, 5, 6]) ...practiceOf(aboutMe, seed: seed).whereType<BuildSentence>(),
      ].first;
      final ta = sentenceWords(build.phrase.lettersTa);
      final en = sentenceWords(build.phrase.lettersEn);
      for (final tile in build.tiles) {
        final at = build.words.indexOf(tile.si);
        expect(tile.letters('ta'), ta[at]);
        expect(tile.letters('en'), en[at]);
      }
    });
  });

  group('listen and reply', () {
    test("pairs a question with the other speaker's answer, once per pair", () {
      for (final (i, lesson) in course.indexed) {
        final known = knownUpTo(i);
        final pairs = replyPairs(lesson, known);
        final lines = lesson.dialogue;
        final expected = <String>{
          for (var l = 0; l + 1 < lines.length; l++)
            if (lines[l].speaker != lines[l + 1].speaker &&
                known[lines[l].phrase]!.si.trim().endsWith('?') &&
                !known[lines[l + 1].phrase]!.si.trim().endsWith('?'))
              '${lines[l].phrase} ${lines[l + 1].phrase}',
        };
        expect(
          pairs.map((pair) => '${pair.$1.phrase} ${pair.$2.phrase}').toList(),
          expected.toList(),
          reason: lesson.id,
        );
      }
      List<String> pairsOf(String id) {
        final at = course.indexWhere((lesson) => lesson.id == id);
        return [for (final (a, b) in replyPairs(course[at], knownUpTo(at))) '${a.phrase} ${b.phrase}'];
      }

      expect(pairsOf('hello'), ['hello.kohomada hello.hondayi']);
      expect(pairsOf('numbers'), isEmpty, reason: 'counting is not answering');
      // Where are you from? is answered with Can you say that again? first: a question back, no pair.
      expect(pairsOf('about-me'), [
        'about-me.oyage-nama about-me.mage-nama',
        'about-me.gama-koheda about-me.mage-gama',
      ]);
    });

    test("says the question in its speaker's voice and offers only plainly wrong statements", () {
      for (final (i, lesson) in course.indexed) {
        final known = knownUpTo(i);
        final pairs = replyPairs(lesson, known);
        final answers = {
          for (final dialogue in course.take(i + 1))
            for (final (_, answer) in replyPairs(dialogue, known)) answer.phrase,
        };
        for (var seed = 1; seed <= 30; seed++) {
          for (final reply in practiceOf(i, seed: seed).whereType<PickReply>()) {
            expect(pairs.any((pair) => pair.$1.phrase == reply.prompt.id && pair.$2.phrase == reply.phrase.id), isTrue);
            expect(asks(reply.prompt), isTrue);
            expect(reply.options[reply.answer], reply.phrase);
            expect(reply.options.map((option) => sentenceWords(option.si).join(' ')).toSet(), hasLength(optionCount));
            final words = sentenceWords(reply.phrase.si).toSet();
            for (final (o, option) in reply.options.indexed) {
              if (o == reply.answer) continue;
              final reason = '${option.id} for ${reply.prompt.id}';
              expect(option.si, isNot(contains('?')), reason: reason);
              expect(answers, isNot(contains(option.id)), reason: reason);
              expect(sentenceWords(option.si).where(words.contains), isEmpty, reason: reason);
            }
            expect(reply.clip, reply.prompt.clips[lesson.cast[reply.speaker]!.voice]);
            expect(reply.replier, isNot(reply.speaker));
          }
        }
      }
    });

    test('skips a question with fewer than three plainly wrong statements to offer', () {
      Phrase phrase(String id, String si) => Phrase(
        id: 'tiny.$id',
        si: si,
        meaning: LocalText(ta: id, en: id),
        lettersTa: si,
        lettersEn: si,
        clips: const {},
      );
      Lesson tiny(List<Phrase> phrases) => Lesson(
        id: 'tiny',
        unit: 'unit',
        order: 1,
        title: const LocalText(ta: 'tiny', en: 'tiny'),
        scene: 'nowhere',
        narrator: 'a',
        cast: const {
          'a': CastMember(
            id: 'a',
            name: LocalText(ta: 'a', en: 'a'),
            voice: 'f2',
          ),
          'b': CastMember(
            id: 'b',
            name: LocalText(ta: 'b', en: 'b'),
            voice: 'm2',
          ),
        },
        dialogue: const [
          Line(speaker: 'a', phrase: 'tiny.ask'),
          Line(speaker: 'b', phrase: 'tiny.answer'),
        ],
        phrases: phrases,
      );
      final asked = [phrase('ask', 'where?'), phrase('answer', 'here now')];
      // One shares a word with the answer and one asks back: neither may be offered.
      final unfit = [phrase('near', 'not here'), phrase('back', 'why?')];
      final fit = [phrase('one', 'yes'), phrase('two', 'no'), phrase('three', 'later')];
      final few = lessonPractice(tiny([...asked, ...unfit, ...fit.skip(1)]), random: Random(1));
      expect(few.whereType<PickReply>(), isEmpty);
      final enough = lessonPractice(tiny([...asked, ...unfit, ...fit]), random: Random(1));
      expect(enough.whereType<PickReply>().single.options.map((option) => option.id).toSet(), {
        'tiny.answer',
        for (final phrase in fit) phrase.id,
      });
    });
  });

  group('asked again', () {
    test('keeps the question and shuffles its options or tiles anew', () {
      final random = Random(3);
      for (final i in course.indexed.map((entry) => entry.$1)) {
        for (final question in practiceOf(i)) {
          final again = question.again(random);
          expect(again.retry, isTrue);
          expect(again.phrase, question.phrase);
          expect(again.speaker, question.speaker);
          expect(again.clip, question.clip);
          switch ((question, again)) {
            case (final PickMeaning first, final PickMeaning second):
              expect(second.options.toSet(), first.options.toSet());
              expect(second.options[second.answer], first.options[first.answer]);
            case (final PickReply first, final PickReply second):
              expect(second.options.toSet(), first.options.toSet());
              expect(second.options[second.answer], first.options[first.answer]);
            case (final BuildSentence first, final BuildSentence second):
              expect(second.words, first.words);
              expect(second.isRight([for (var t = 0; t < second.tiles.length; t++) t]), isFalse);
            default:
              fail('the kind changed');
          }
        }
      }
    });
  });

  group('a review', () {
    test('asks one pick or build per due phrase, in order, from its own and earlier lessons', () {
      final due = [for (final lesson in course) ...lesson.phrases.take(3)];
      for (final seed in [1, 2, 3]) {
        final practice = reviewPractice(due, lessons: course, random: Random(seed));
        expect(practice.map((question) => question.phrase), due);
        for (final question in practice) {
          expect(question, anyOf(isA<PickMeaning>(), isA<BuildSentence>()));
          if (question is BuildSentence) expect(sentenceWords(question.phrase.si).length, greaterThan(1));
          if (question is PickMeaning) {
            final order = course.indexWhere((lesson) => lesson.id == question.phrase.lessonId);
            final allowed = knownUpTo(order).values.map((phrase) => phrase.meaning).toSet();
            expect(allowed.containsAll(question.options), isTrue);
          }
        }
      }
      final kinds = {
        for (var seed = 1; seed <= 10; seed++)
          for (final question in reviewPractice(due, lessons: course, random: Random(seed))) question.runtimeType,
      };
      expect(kinds, {PickMeaning, BuildSentence});
    });

    test('skips a phrase whose lesson it was not given', () {
      final practice = reviewPractice(course.last.phrases, lessons: course.take(1).toList(), random: Random(1));
      expect(practice, isEmpty);
    });
  });
}
