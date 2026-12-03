import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/core/content/content.dart';
import 'package:kiyo/features/lesson/exercises.dart';

import '../../support/letters_fixture.dart';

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

  group('letters and signs', () {
    late LetterSet first;
    late LetterSet second;
    late List<Sign> signs;
    late CastMember narrator;

    setUpAll(() async {
      final letters = await lettersContent();
      first = await letters.letterSet(LettersFixture.first);
      second = await letters.letterSet(LettersFixture.second);
      signs = await letters.signs();
      narrator = course.first.cast[course.first.narrator]!;
    });

    /// [set] and the sets before it on the fixture's path.
    List<LetterSet> upTo(LetterSet set) => set == second ? [first, second] : [first];

    List<Exercise> setPractice(LetterSet set, {int seed = 1}) => letterPractice(
      set,
      earlier: upTo(set).where((other) => other != set).toList(),
      later: set == first ? [second] : const [],
      signs: signs,
      narrator: narrator,
      random: Random(seed),
    );

    Set<LocalText> letterMeanings(Iterable<LetterSet> sets) => {
      for (final set in sets)
        for (final letter in set.letters) LocalText(ta: letter.ta, en: letter.en),
    };

    Set<LocalText> wordMeanings(Iterable<LetterSet> sets) => {
      for (final set in sets)
        for (final word in set.words) word.meaning,
    };

    void distinct(List<LocalText> options, {required String reason}) {
      expect(options.map((option) => option.ta).toSet(), hasLength(options.length), reason: reason);
      expect(options.map((option) => option.en.toLowerCase()).toSet(), hasLength(options.length), reason: reason);
    }

    test('a set asks a PickLetter for every letter, then a ReadSign for every word', () {
      for (final set in [first, second]) {
        for (final seed in [1, 2, 3]) {
          final practice = setPractice(set, seed: seed);
          final letters = set.letters.length;
          expect(practice, hasLength(letters + set.words.length));
          expect(practice.take(letters), everyElement(isA<PickLetter>()));
          expect(practice.skip(letters), everyElement(isA<ReadSign>()));
          expect(practice.take(letters).map((pick) => pick.phrase.id).toSet(), {
            for (var n = 1; n <= letters; n++) '${set.id}.letter-$n',
          });
          expect(practice.skip(letters).map((read) => read.phrase).toSet(), set.words.toSet());
          expect(practice.every((question) => !question.retry), isTrue);
        }
      }
    });

    test('a letter is asked as a phrase of its own, with no clip', () {
      final picks = setPractice(first).whereType<PickLetter>();
      for (final (i, letter) in first.letters.indexed) {
        final pick = picks.singleWhere((pick) => pick.phrase.id == '${first.id}.letter-${i + 1}');
        expect(pick.phrase.si, letter.si);
        expect(pick.phrase.meaning, LocalText(ta: letter.ta, en: letter.en));
        expect((pick.phrase.lettersTa, pick.phrase.lettersEn), (letter.ta, letter.en));
        expect(pick.phrase.clips, isEmpty);
        expect((pick.speaker, pick.clip), (narrator.id, null));
      }
    });

    test('a PickLetter offers its sound and three others from this and earlier sets, no two alike', () {
      for (final set in [first, second]) {
        final allowed = letterMeanings(upTo(set));
        for (final seed in [1, 2, 3, 4]) {
          for (final pick in setPractice(set, seed: seed).whereType<PickLetter>()) {
            expect(pick.options, hasLength(optionCount), reason: pick.phrase.id);
            expect(pick.options[pick.answer], pick.phrase.meaning);
            distinct(pick.options, reason: pick.phrase.id);
            expect(allowed.containsAll(pick.options), isTrue, reason: pick.phrase.id);
          }
        }
      }
      final earlier = letterMeanings([first]);
      expect(
        setPractice(second).whereType<PickLetter>().where((pick) => pick.options.any(earlier.contains)),
        isNotEmpty,
      );
    });

    test('a ReadSign shows its word on one of its boards, or none, said back by the narrator', () {
      final boards = <String, Set<String?>>{};
      for (final set in [first, second]) {
        for (var seed = 1; seed <= 20; seed++) {
          for (final read in setPractice(set, seed: seed).whereType<ReadSign>()) {
            (boards[read.phrase.id] ??= {}).add(read.sign?.id);
            expect(read.clip, isNotNull);
            expect((read.speaker, read.clip), (narrator.id, read.phrase.clips[narrator.voice]));
          }
        }
      }
      expect(boards, {
        '${first.id}.matara': {'bus-matara', 'street-matara'},
        '${first.id}.tara': {'shop-tara'},
        '${second.id}.galla': {null},
        '${second.id}.gila': {'office-gila'},
        '${second.id}.lama': {null},
        '${second.id}.rata': {null},
      });
    });

    test("a ReadSign offers its word's meaning and three known words', no two alike", () {
      final allowed = wordMeanings(upTo(second));
      for (final seed in [1, 2, 3, 4]) {
        for (final read in setPractice(second, seed: seed).whereType<ReadSign>()) {
          expect(read.options, hasLength(optionCount), reason: read.phrase.id);
          expect(read.options[read.answer], read.phrase.meaning);
          distinct(read.options, reason: read.phrase.id);
          expect(allowed.containsAll(read.options), isTrue, reason: read.phrase.id);
        }
      }
    });

    test("the first set's ReadSigns offer four meanings from its two words, later sets' filling up", () {
      expect(first.words, hasLength(2));
      final everyWord = wordMeanings([first, second]);
      for (var seed = 1; seed <= 8; seed++) {
        for (final read in setPractice(first, seed: seed).whereType<ReadSign>()) {
          expect(read.options, hasLength(optionCount), reason: read.phrase.id);
          expect(read.options[read.answer], read.phrase.meaning);
          distinct(read.options, reason: read.phrase.id);
          expect(everyWord.containsAll(read.options), isTrue, reason: read.phrase.id);
          final known = first.words.singleWhere((word) => word != read.phrase);
          expect(read.options, contains(known.meaning), reason: 'known words come first');
        }
      }
      expect(setPractice(first, seed: 3), setPractice(first, seed: 3), reason: 'seeded');
      // With no later set there is nothing to fill up with.
      final alone = letterPractice(first, signs: signs, narrator: narrator, random: Random(1));
      expect(alone.whereType<ReadSign>().map((read) => read.options.length), everyElement(2));
    });

    test('a set of fewer than four letters known fills its PickLetters up from later sets', () {
      const tiny = LetterSet(
        id: 'tiny',
        title: LocalText(ta: 'tiny', en: 'tiny'),
        letters: [
          LetterItem(si: 'x', ta: 'ta-x', en: 'x'),
          LetterItem(si: 'y', ta: 'ta-y', en: 'y'),
        ],
        words: [],
      );
      final allowed = {
        ...letterMeanings([tiny]),
        ...letterMeanings([first, second]),
      };
      for (final seed in [1, 2, 3, 4]) {
        final picks = letterPractice(
          tiny,
          later: [first, second],
          signs: signs,
          narrator: narrator,
          random: Random(seed),
        ).whereType<PickLetter>();
        for (final pick in picks) {
          expect(pick.options, hasLength(optionCount), reason: pick.phrase.id);
          expect(pick.options[pick.answer], pick.phrase.meaning);
          distinct(pick.options, reason: pick.phrase.id);
          expect(allowed.containsAll(pick.options), isTrue, reason: pick.phrase.id);
          final known = picks.singleWhere((other) => other != pick).phrase.meaning;
          expect(pick.options, contains(known), reason: 'known letters come first');
        }
      }
      final alone = letterPractice(tiny, signs: signs, narrator: narrator, random: Random(1));
      expect(alone.whereType<PickLetter>().map((pick) => pick.options.length), everyElement(2));
    });

    test('never offers two options that read alike in Tamil or in English', () {
      Phrase word(String slug, String ta, String en) => Phrase(
        id: 'alike.$slug',
        si: slug,
        meaning: LocalText(ta: ta, en: en),
        lettersTa: slug,
        lettersEn: slug,
        clips: const {},
      );
      final alike = LetterSet(
        id: 'alike',
        title: const LocalText(ta: 'alike', en: 'alike'),
        letters: const [
          // The same English letters, as dental and retroflex na, la and da have; the case aside.
          LetterItem(si: 'n1', ta: 'ta-n-dental', en: 'na'),
          LetterItem(si: 'n2', ta: 'ta-n-retroflex', en: 'na'),
          LetterItem(si: 'l1', ta: 'ta-l-dental', en: 'la'),
          LetterItem(si: 'l2', ta: 'ta-l-retroflex', en: 'La'),
          // Both lines the same, as tha and its aspirate have.
          LetterItem(si: 't1', ta: 'ta-th', en: 'tha'),
          LetterItem(si: 't2', ta: 'ta-th', en: 'tha'),
          // The same Tamil letter only.
          LetterItem(si: 's1', ta: 'ta-s', en: 'sa'),
          LetterItem(si: 's2', ta: 'ta-s', en: 'sha'),
          LetterItem(si: 'm', ta: 'ta-m', en: 'ma'),
        ],
        words: [
          word('exit', 'ta-exit', 'Exit'),
          word('way-out', 'ta-way-out', 'exit'),
          word('market', 'ta-market', 'Market'),
          word('fair', 'ta-market', 'Fair'),
          word('bank', 'ta-bank', 'Bank'),
          word('school', 'ta-school', 'School'),
        ],
      );
      for (var seed = 1; seed <= 30; seed++) {
        for (final question in letterPractice(alike, signs: signs, narrator: narrator, random: Random(seed))) {
          final options = switch (question) {
            PickLetter(:final options) || ReadSign(:final options) => options,
            _ => fail('only letters and signs'),
          };
          expect(options, hasLength(optionCount), reason: question.phrase.id);
          expect(options, contains(question.phrase.meaning));
          distinct(options, reason: '${question.phrase.id}, seed $seed');
        }
      }
    });

    test("the course's own sets offer four options each, never two that read alike", () async {
      final path = (await content.course()).path;
      final sets = [
        for (final item in path)
          if (item.kind == PathKind.letters) await content.letterSet(item.id),
      ];
      final boards = await content.signs();
      for (final (i, set) in sets.indexed) {
        for (var seed = 1; seed <= 10; seed++) {
          final practice = letterPractice(
            set,
            earlier: sets.sublist(0, i),
            later: sets.sublist(i + 1),
            signs: boards,
            narrator: narrator,
            random: Random(seed),
          );
          for (final question in practice) {
            final options = switch (question) {
              PickLetter(:final options) || ReadSign(:final options) => options,
              _ => fail('only letters and signs'),
            };
            expect(options, hasLength(optionCount), reason: question.phrase.id);
            distinct(options, reason: '${question.phrase.id}, seed $seed');
          }
        }
      }
    });

    test('a set is the same for the same seed and shuffled by another', () {
      expect(setPractice(first, seed: 5), setPractice(first, seed: 5));
      final orders = {
        for (final seed in [1, 2, 3, 4]) setPractice(first, seed: seed).map((question) => question.phrase.id).join(' '),
      };
      expect(orders.length, greaterThan(1));
    });

    test('asked again, a PickLetter or ReadSign keeps its question and board and shuffles its options', () {
      final random = Random(3);
      for (final question in setPractice(second)) {
        final again = question.again(random);
        expect(again.retry, isTrue);
        expect((again.phrase, again.speaker, again.clip), (question.phrase, question.speaker, question.clip));
        switch ((question, again)) {
          case (final PickLetter asked, final PickLetter retried):
            expect(retried.options.toSet(), asked.options.toSet());
            expect(retried.options[retried.answer], asked.options[asked.answer]);
          case (final ReadSign asked, final ReadSign retried):
            expect(retried.sign, asked.sign);
            expect(retried.options.toSet(), asked.options.toSet());
            expect(retried.options[retried.answer], asked.options[asked.answer]);
          default:
            fail('the kind changed');
        }
      }
    });

    test("a letter's card shows the set's first word with the letter in it, or with its sign", () {
      Phrase? example(LetterSet set, String si) => exampleOf(set, set.letters.firstWhere((letter) => letter.si == si));
      expect(example(first, 'a')?.id, '${first.id}.matara');
      expect(example(first, 'r')?.id, '${first.id}.matara');
      expect(example(second, 'l')?.id, '${second.id}.galla');
      // A vowel sign shown on its carrier: a word with the sign uses it.
      expect(example(first, 'kA')?.id, '${first.id}.matara');
      expect(example(second, 'kI')?.id, '${second.id}.gila');
      expect(example(first, 'u'), isNull);
      expect(example(second, 'G'), isNull);
    });

    test('a review asks a due sign word as a ReadSign, offering its set and earlier ones first', () {
      final hello = course.first;
      final due = [first.words[0], hello.phrases[0], second.words[2], first.words[1]];
      final everyWord = wordMeanings([first, second]);
      for (final seed in [1, 2, 3]) {
        final practice = reviewPractice(
          due,
          lessons: course,
          sets: [first, second],
          signs: signs,
          random: Random(seed),
        );
        expect(practice.map((question) => question.phrase), due);
        expect(practice[1], anyOf(isA<PickMeaning>(), isA<BuildSentence>()));
        final reads = practice.whereType<ReadSign>().toList();
        expect(reads.map((read) => read.phrase), [due[0], due[2], due[3]]);
        expect(reads.first.sign?.word, due[0].id);
        for (final read in reads) {
          expect(read.options, hasLength(optionCount), reason: read.phrase.id);
          expect(read.options[read.answer], read.phrase.meaning);
          distinct(read.options, reason: read.phrase.id);
          expect(everyWord.containsAll(read.options), isTrue, reason: read.phrase.id);
          expect((read.speaker, read.clip), (narrator.id, read.phrase.clips[narrator.voice]));
        }
        // The first set's two words: the other one is always offered before a later set's.
        expect(reads.first.options, contains(first.words[1].meaning));
        expect(reads.last.options, contains(first.words[0].meaning));
      }
    });

    test('a review skips a sign word whose set it was not given', () {
      expect(reviewPractice(first.words, lessons: course, sets: [second], signs: signs, random: Random(1)), isEmpty);
    });

    test('a lesson mixes in two ReadSigns on words of the finished sets, its own questions unchanged', () {
      final at = course.indexWhere((lesson) => lesson.id == 'about-me');
      final known = wordMeanings([first, second]);
      for (final seed in [1, 2, 3, 4]) {
        final mixed = lessonPractice(
          course[at],
          earlier: course.sublist(0, at),
          finished: [first, second],
          signs: signs,
          random: Random(seed),
        );
        final reads = mixed.whereType<ReadSign>().toList();
        expect(reads, hasLength(lessonSigns));
        expect(reads.map((read) => read.phrase.id).toSet(), hasLength(lessonSigns), reason: 'two different words');
        expect(mixed.where((question) => question is! ReadSign), unorderedEquals(practiceOf(at, seed: seed)));
        expect(mixed.first, isA<PickMeaning>());
        for (final (j, question) in mixed.indexed) {
          for (final (k, pick) in mixed.indexed) {
            if (pick is PickMeaning && question is! PickMeaning && question.uses(pick.phrase.id)) {
              expect(k, lessThan(j), reason: 'seed $seed');
            }
          }
        }
        for (final read in reads) {
          expect([...first.words, ...second.words], contains(read.phrase));
          expect(read.options[read.answer], read.phrase.meaning);
          distinct(read.options, reason: read.phrase.id);
          expect(known.containsAll(read.options), isTrue, reason: read.phrase.id);
          expect((read.speaker, read.clip), narrationOf(course[at], read.phrase));
        }
      }
      List<ReadSign> after(List<LetterSet> finished, {List<LetterSet> others = const []}) => lessonPractice(
        course[at],
        earlier: course.sublist(0, at),
        finished: finished,
        others: others,
        signs: signs,
        random: Random(1),
      ).whereType<ReadSign>().toList();
      expect(after([second]).map((read) => read.phrase.lessonId).toSet(), {second.id});
      expect(after(const [], others: [first, second]), isEmpty);
      // Only the first set finished: its two words are read, the unfinished set filling up their options.
      final early = after([first], others: [second]);
      expect(early.map((read) => read.phrase).toSet(), first.words.toSet());
      for (final read in early) {
        expect(read.options, hasLength(optionCount), reason: read.phrase.id);
        distinct(read.options, reason: read.phrase.id);
        expect(read.options, contains(first.words.singleWhere((word) => word != read.phrase).meaning));
      }
      expect(after([first]).map((read) => read.options.length), everyElement(2));
    });
  });

  group('speak and check', () {
    List<Exercise> spoken(int i, {int seed = 1}) =>
        lessonPractice(course[i], earlier: course.sublist(0, i), speak: true, random: Random(seed));

    test('asks up to two phrases of two or more words to be said, after their picks, in the voice met', () {
      for (final (i, lesson) in course.indexed) {
        final sentences = lesson.phrases.where((phrase) => sentenceWords(phrase.si).length > 1).length;
        for (var seed = 1; seed <= 20; seed++) {
          final practice = spoken(i, seed: seed);
          final says = practice.whereType<SayPhrase>().toList();
          expect(says, hasLength(min(lessonSays, sentences)), reason: '${lesson.id} seed $seed');
          expect(says.map((say) => say.phrase.id).toSet(), hasLength(says.length));
          for (final say in says) {
            expect(sentenceWords(say.phrase.si).length, greaterThan(1));
            expect(say.retry, isFalse);
            expect(say.again(Random(seed)), same(say), reason: 'never asked again');
            final at = practice.indexOf(say);
            final pick = practice.indexWhere((q) => q is PickMeaning && q.phrase.id == say.phrase.id);
            expect(pick, lessThan(at), reason: '${lesson.id} seed $seed');
            expect((say.speaker, say.clip), voiceOf(lesson, say.phrase));
          }
        }
      }
    });

    test('leaves the rest of the practice as it was', () {
      for (final i in course.indexed.map((entry) => entry.$1)) {
        for (final seed in [1, 2, 3]) {
          final mixed = spoken(i, seed: seed);
          expect(mixed.where((question) => question is! SayPhrase), unorderedEquals(practiceOf(i, seed: seed)));
          expect(mixed.first, isA<PickMeaning>());
        }
      }
    });

    test('asks nothing of a lesson of single words', () {
      final at = course.indexWhere((lesson) => lesson.id == 'numbers');
      expect(spoken(at).whereType<SayPhrase>(), isEmpty);
    });
  });
}
