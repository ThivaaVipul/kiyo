import 'dart:math';

import 'package:equatable/equatable.dart';

import 'package:kiyo/core/content/content.dart';

/// The size a lesson's practice aims for: a listen and pick per phrase, topped up with the other kinds.
const practiceTarget = 10;

/// The fewest build and reply questions a lesson mixes in, when it has them.
const practiceMix = 2;

/// The options a pick shows: the answer and three distractors.
const optionCount = 4;

/// The most Read the sign questions a lesson mixes in, on words of the letter sets the learner has finished.
const lessonSigns = 2;

/// The most Say questions a lesson mixes in, when Speak and check is offered.
const lessonSays = 2;

final _space = RegExp(r'\s+');
final _trailing = RegExp(r'\p{P}+$', unicode: true);

/// The words of [text] as tiles show them: split on spaces, trailing punctuation dropped, since a
/// learner builds the words and the punctuation only follows them.
List<String> sentenceWords(String text) => [
  for (final word in text.trim().split(_space))
    if (word.replaceFirst(_trailing, '') case final bare when bare.isNotEmpty) bare,
];

/// One question of a session. Answering it rates [phrase].
sealed class Exercise extends Equatable {
  const Exercise({required this.phrase, required this.speaker, required this.clip, required this.retry});

  final Phrase phrase;

  /// The cast member who says the prompt, drawn beside its play button.
  final String speaker;

  /// The prompt in [speaker]'s voice; null if it was never voiced.
  final Clip? clip;

  /// A missed question asked again at the end of the session.
  final bool retry;

  /// This question asked again, its options or tiles shuffled anew.
  Exercise again(Random random);

  /// Whether this question draws on the phrase [id], so it comes after that phrase's own pick.
  bool uses(String id) => phrase.id == id;

  @override
  List<Object?> get props => [phrase, speaker, clip, retry];
}

/// Listen and pick the meaning.
final class PickMeaning extends Exercise {
  const PickMeaning({
    required super.phrase,
    required super.speaker,
    required super.clip,
    required this.options,
    required this.answer,
    super.retry = false,
  });

  final List<LocalText> options;
  final int answer;

  @override
  PickMeaning again(Random random) {
    final order = _order(options.length, random);
    return PickMeaning(
      phrase: phrase,
      speaker: speaker,
      clip: clip,
      options: [for (final i in order) options[i]],
      answer: order.indexOf(answer),
      retry: true,
    );
  }

  @override
  List<Object?> get props => [...super.props, options, answer];
}

/// One word tile: a Sinhala word with the same word in Tamil and English letters.
class Tile extends Equatable {
  const Tile({required this.si, this.ta, this.en});

  final String si;

  /// Null when the helper line doesn't split into as many words as the Sinhala.
  final String? ta;
  final String? en;

  String? letters(String language) => language == 'en' ? en : ta;

  @override
  List<Object?> get props => [si, ta, en];
}

/// Build the sentence from word tiles.
final class BuildSentence extends Exercise {
  const BuildSentence({
    required super.phrase,
    required super.speaker,
    required super.clip,
    required this.tiles,
    required this.words,
    super.retry = false,
  });

  /// The phrase's words, shuffled.
  final List<Tile> tiles;

  /// The words in order: the answer.
  final List<String> words;

  /// Whether the tiles at [placed], indexes into [tiles] in order, say the phrase. Words are compared,
  /// so two tiles with the same word are interchangeable.
  bool isRight(List<int> placed) =>
      placed.length == words.length &&
      [for (final (i, tile) in placed.indexed) tiles[tile].si == words[i]].every((same) => same);

  @override
  BuildSentence again(Random random) => BuildSentence(
    phrase: phrase,
    speaker: speaker,
    clip: clip,
    tiles: _scramble(tiles, words, random),
    words: words,
    retry: true,
  );

  @override
  List<Object?> get props => [...super.props, tiles, words];
}

/// Listen and reply: a dialogue line plays and the learner picks the line that answers it. [phrase] is
/// the reply; [speaker] and [clip] say the [prompt].
final class PickReply extends Exercise {
  const PickReply({
    required super.phrase,
    required super.speaker,
    required super.clip,
    required this.prompt,
    required this.replier,
    required this.options,
    required this.answer,
    super.retry = false,
  });

  final Phrase prompt;

  /// Who answers in the dialogue.
  final String replier;
  final List<Phrase> options;
  final int answer;

  @override
  bool uses(String id) => super.uses(id) || prompt.id == id;

  @override
  PickReply again(Random random) {
    final order = _order(options.length, random);
    return PickReply(
      phrase: phrase,
      speaker: speaker,
      clip: clip,
      prompt: prompt,
      replier: replier,
      options: [for (final i in order) options[i]],
      answer: order.indexOf(answer),
      retry: true,
    );
  }

  @override
  List<Object?> get props => [...super.props, prompt, replier, options, answer];
}

/// Letters: a Sinhala letter shown large; the learner picks the same sound in Tamil letters (English letters in
/// English). [phrase] is the letter as a phrase: its Sinhala the letter, its meaning the Tamil and English letters,
/// with no clip.
final class PickLetter extends Exercise {
  const PickLetter({
    required super.phrase,
    required super.speaker,
    required this.options,
    required this.answer,
    super.retry = false,
  }) : super(clip: null);

  final List<LocalText> options;
  final int answer;

  @override
  PickLetter again(Random random) {
    final order = _order(options.length, random);
    return PickLetter(
      phrase: phrase,
      speaker: speaker,
      options: [for (final i in order) options[i]],
      answer: order.indexOf(answer),
      retry: true,
    );
  }

  @override
  List<Object?> get props => [...super.props, options, answer];
}

/// Read the sign: a board drawn in the app shows a sign word ([phrase]); the learner picks what it says. Its clip is
/// said back after a right answer, never before: the point is reading.
final class ReadSign extends Exercise {
  const ReadSign({
    required super.phrase,
    required super.speaker,
    required super.clip,
    required this.sign,
    required this.options,
    required this.answer,
    super.retry = false,
  });

  /// The board, or null for a word drawn on a plain notice.
  final Sign? sign;
  final List<LocalText> options;
  final int answer;

  @override
  ReadSign again(Random random) {
    final order = _order(options.length, random);
    return ReadSign(
      phrase: phrase,
      speaker: speaker,
      clip: clip,
      sign: sign,
      options: [for (final i in order) options[i]],
      answer: order.indexOf(answer),
      retry: true,
    );
  }

  @override
  List<Object?> get props => [...super.props, sign, options, answer];
}

/// Speak and check: the learner says [phrase], which [speaker] can say first, and the phone's recognizer checks it.
/// Practice only: a miss never rates the phrase, and the question is never asked again.
final class SayPhrase extends Exercise {
  const SayPhrase({required super.phrase, required super.speaker, required super.clip}) : super(retry: false);

  @override
  SayPhrase again(Random random) => this;
}

/// Who says [phrase] in [lesson]'s practice, and the clip in their voice: whoever says it in the
/// dialogue, so the learner hears the voice they met it in, otherwise the narrator.
(String, Clip?) voiceOf(Lesson lesson, Phrase phrase) {
  for (final line in lesson.dialogue) {
    if (line.phrase != phrase.id) continue;
    if (phrase.clips[lesson.cast[line.speaker]?.voice] case final clip?) return (line.speaker, clip);
  }
  return narrationOf(lesson, phrase);
}

/// The narrator saying [phrase], as on its phrase card; anyone in the cast whose voice has it if the
/// narrator's doesn't.
(String, Clip?) narrationOf(Lesson lesson, Phrase phrase) {
  if (phrase.clips[lesson.cast[lesson.narrator]?.voice] case final clip?) return (lesson.narrator, clip);
  for (final member in lesson.cast.values) {
    if (phrase.clips[member.voice] case final clip?) return (member.id, clip);
  }
  return (lesson.narrator, null);
}

/// Whether [phrase] asks something: its Sinhala ends with a question mark.
bool asks(Phrase phrase) => phrase.si.trim().endsWith('?');

/// The dialogue's questions and their answers: a line that asks something, then the other speaker's
/// next line, which doesn't ask back. Each pair of phrases once; lines whose phrases aren't in [known]
/// are skipped.
List<(Line, Line)> replyPairs(Lesson lesson, Map<String, Phrase> known) {
  final seen = <String>{};
  final lines = lesson.dialogue;
  return [
    for (var i = 0; i + 1 < lines.length; i++)
      if ((known[lines[i].phrase], known[lines[i + 1].phrase]) case (final question?, final answer?)
          when lines[i + 1].speaker != lines[i].speaker &&
              asks(question) &&
              !asks(answer) &&
              seen.add('${question.id} ${answer.id}'))
        (lines[i], lines[i + 1]),
  ];
}

/// A lesson's practice, shuffled by [random]: listen and pick for every phrase it teaches, then build
/// the sentence and listen and reply in turns until it holds about [practiceTarget], each after the
/// picks it draws on. Distractors come from this lesson first, then [earlier] lessons. Up to [lessonSigns]
/// words of the [finished] letter sets are read off their [signs] among them, the course's [others] sets
/// filling up their options when the finished words are too few. With [speak], up to [lessonSays] phrases of
/// two or more words are to be said too.
List<Exercise> lessonPractice(
  Lesson lesson, {
  List<Lesson> earlier = const [],
  List<LetterSet> finished = const [],
  List<LetterSet> others = const [],
  List<Sign> signs = const [],
  bool speak = false,
  required Random random,
}) {
  final older = [for (final before in earlier) ...before.phrases];
  final known = {
    for (final phrase in [...older, ...lesson.phrases]) phrase.id: phrase,
  };
  final picks = [for (final phrase in lesson.phrases) _pick(lesson, phrase, older, random)]..shuffle(random);
  final builds = [
    for (final phrase in lesson.phrases)
      if (sentenceWords(phrase.si).length > 1) phrase,
  ]..shuffle(random);
  // Every answer the course has given to a question so far: none of them is ever a wrong option.
  final answers = {
    for (final dialogue in [...earlier, lesson])
      for (final (_, answer) in replyPairs(dialogue, known)) answer.phrase,
  };
  final replies = [for (final pair in replyPairs(lesson, known)) ?_reply(lesson, pair, answers, known, older, random)]
    ..shuffle(random);
  final wanted = max(practiceMix, practiceTarget - picks.length);
  final extras = <Exercise>[];
  var b = 0;
  var r = 0;
  while (extras.length < wanted && (b < builds.length || r < replies.length)) {
    final build = r == replies.length || (b < builds.length && extras.length.isEven);
    extras.add(build ? _build(lesson, builds[b++], random) : replies[r++]);
  }
  // Drawn after the rest, so the lesson's own questions are the same whichever sets are finished.
  for (final read in _signReads(lesson, finished, others, signs, random)) {
    extras.insert(random.nextInt(extras.length + 1), read);
  }
  // Last of all, so the rest is the same whether or not the phone can listen.
  if (speak) {
    for (final say in _says(lesson, random)) {
      extras.insert(random.nextInt(extras.length + 1), say);
    }
  }
  return _arrange(picks, extras);
}

/// Up to [lessonSays] of [lesson]'s phrases of two or more words, each said first in the voice it was met in.
List<SayPhrase> _says(Lesson lesson, Random random) {
  final sentences = [
    for (final phrase in lesson.phrases)
      if (sentenceWords(phrase.si).length > 1) phrase,
  ]..shuffle(random);
  SayPhrase say(Phrase phrase) {
    final (speaker, clip) = voiceOf(lesson, phrase);
    return SayPhrase(phrase: phrase, speaker: speaker, clip: clip);
  }

  return [for (final phrase in sentences.take(lessonSays)) say(phrase)];
}

/// A review's practice: one question per due phrase in the order given. A lesson's phrase is listen and
/// pick, or for a phrase of two or more words, half the time, build the sentence; a letter set's word is
/// read off one of its [signs]. [lessons] are the course's lessons up to the last one a phrase comes
/// from, for the voices and the distractors; the first of them also lends its narrator to the words.
/// [sets] are the course's letter sets in path order: a word's own and earlier ones give its options,
/// later ones fill them up when those are too few.
List<Exercise> reviewPractice(
  List<Phrase> due, {
  required List<Lesson> lessons,
  List<LetterSet> sets = const [],
  List<Sign> signs = const [],
  required Random random,
}) {
  final byId = {for (final lesson in lessons) lesson.id: lesson};
  final setAt = {for (final (i, set) in sets.indexed) set.id: i};
  final opening = lessons.firstOrNull;
  return [
    for (final phrase in due)
      if (byId[phrase.lessonId] case final lesson?)
        sentenceWords(phrase.si).length > 1 && random.nextBool()
            ? _build(lesson, phrase, random)
            : _pick(lesson, phrase, [
                for (final other in lessons)
                  if (other.order < lesson.order) ...other.phrases,
              ], random)
      else if ((setAt[phrase.lessonId], opening) case (final at?, final first?))
        _read(
          phrase,
          (
            own: sets[at].words,
            older: [for (final set in sets.take(at)) ...set.words],
            spare: [for (final set in sets.skip(at + 1)) ...set.words],
          ),
          signs,
          narrationOf(first, phrase),
          random,
        ),
  ];
}

/// A letter set's practice, shuffled by [random]: a PickLetter for every letter, then a ReadSign for
/// every word, read off one of its [signs] and said back by [narrator]. Wrong options come from this
/// set first, then [earlier] sets; the options are meanings, so [later] sets fill them up when those are
/// too few.
List<Exercise> letterPractice(
  LetterSet set, {
  List<LetterSet> earlier = const [],
  List<LetterSet> later = const [],
  List<Sign> signs = const [],
  required CastMember narrator,
  required Random random,
}) {
  final letters = (
    own: letterPhrases(set),
    older: [for (final before in earlier) ...letterPhrases(before)],
    spare: [for (final after in later) ...letterPhrases(after)],
  );
  final picks = [for (final letter in letters.own) _pickLetter(letter, letters, narrator.id, random)]..shuffle(random);
  final words = (
    own: set.words,
    older: [for (final before in earlier) ...before.words],
    spare: [for (final after in later) ...after.words],
  );
  final reads = [
    for (final word in set.words) _read(word, words, signs, (narrator.id, word.clips[narrator.voice]), random),
  ]..shuffle(random);
  return [...picks, ...reads];
}

/// [set]'s letters as PickLetter asks them: ids `<set id>.letter-<n>` counting from 1, the letter as the
/// Sinhala, its Tamil and English letters as both the meaning and the helper lines, and no clips.
List<Phrase> letterPhrases(LetterSet set) => [
  for (final (i, letter) in set.letters.indexed)
    Phrase(
      id: '${set.id}.letter-${i + 1}',
      si: letter.si,
      meaning: LocalText(ta: letter.ta, en: letter.en),
      lettersTa: letter.ta,
      lettersEn: letter.en,
      clips: const {},
    ),
];

/// A word of [set] that uses [letter], for its card: the first with the letter in it, otherwise, for a
/// sign shown on its carrier (a vowel sign on ka), the first with the sign. Null when none does.
Phrase? exampleOf(LetterSet set, LetterItem letter) {
  final si = letter.si;
  if (si.isEmpty) return null;
  Phrase? having(String part) => set.words.where((word) => word.si.contains(part)).firstOrNull;
  return having(si) ?? (si.length > 1 ? having(si.substring(1)) : null);
}

PickMeaning _pick(Lesson lesson, Phrase phrase, List<Phrase> older, Random random) {
  final candidates = _candidates(lesson.phrases, older, random, skip: (p) => p.id == phrase.id);
  final (options, answer) = _options(phrase.meaning, candidates, random);
  final (speaker, clip) = voiceOf(lesson, phrase);
  return PickMeaning(phrase: phrase, speaker: speaker, clip: clip, options: options, answer: answer);
}

/// Where a letter's or a sign word's wrong options come from: its own set, the sets learned before it,
/// then, only when those are too few, spare ones not learned yet. Options are meanings, so a learner
/// needs no Sinhala to rule a spare one out.
typedef _Pool = ({List<Phrase> own, List<Phrase> older, List<Phrase> spare});

PickLetter _pickLetter(Phrase letter, _Pool pool, String speaker, Random random) {
  final candidates = _candidates(pool.own, pool.older, random, skip: (p) => p.id == letter.id);
  final (options, answer) = _options(letter.meaning, candidates, random, spare: pool.spare);
  return PickLetter(phrase: letter, speaker: speaker, options: options, answer: answer);
}

/// Read the sign on [word]: one of its boards in [signs], or none; its meaning among the words of
/// [pool]; said back in [voice].
ReadSign _read(Phrase word, _Pool pool, List<Sign> signs, (String, Clip?) voice, Random random) {
  final candidates = _candidates(pool.own, pool.older, random, skip: (p) => p.id == word.id);
  final (options, answer) = _options(word.meaning, candidates, random, spare: pool.spare);
  final boards = [
    for (final sign in signs)
      if (sign.word == word.id) sign,
  ];
  final (speaker, clip) = voice;
  return ReadSign(
    phrase: word,
    speaker: speaker,
    clip: clip,
    sign: boards.isEmpty ? null : boards[random.nextInt(boards.length)],
    options: options,
    answer: answer,
  );
}

/// Up to [lessonSigns] words of the [finished] sets, read off their boards and said back by [lesson]'s
/// narrator; wrong options come from the finished sets' words, then from the [others].
List<ReadSign> _signReads(
  Lesson lesson,
  List<LetterSet> finished,
  List<LetterSet> others,
  List<Sign> signs,
  Random random,
) {
  final words = [
    for (final set in finished)
      for (final word in set.words) (set, word),
  ]..shuffle(random);
  return [
    for (final (set, word) in words.take(lessonSigns))
      _read(
        word,
        (
          own: set.words,
          older: [
            for (final other in finished)
              if (other.id != set.id) ...other.words,
          ],
          spare: [for (final other in others) ...other.words],
        ),
        signs,
        narrationOf(lesson, word),
        random,
      ),
  ];
}

/// The options of a pick, shuffled, and where [answer] landed: [answer] and up to three distractors
/// from [candidates] in their order, then from [spare] in a random order when those run out, no two
/// meaning the same.
(List<LocalText>, int) _options(
  LocalText answer,
  List<Phrase> candidates,
  Random random, {
  List<Phrase> spare = const [],
}) {
  final chosen = [answer];
  void offer(List<Phrase> phrases) {
    for (final other in phrases) {
      if (chosen.length == optionCount) return;
      if (!chosen.any((meaning) => _sameMeaning(meaning, other.meaning))) chosen.add(other.meaning);
    }
  }

  offer(candidates);
  // Shuffled only when needed, so the draws stay as they were whenever the known ones suffice.
  if (chosen.length < optionCount && spare.isNotEmpty) offer([...spare]..shuffle(random));
  final order = _order(chosen.length, random);
  return ([for (final i in order) chosen[i]], order.indexOf(0));
}

BuildSentence _build(Lesson lesson, Phrase phrase, Random random) {
  final words = sentenceWords(phrase.si);
  final ta = sentenceWords(phrase.lettersTa);
  final en = sentenceWords(phrase.lettersEn);
  final tiles = [
    for (final (i, word) in words.indexed)
      Tile(si: word, ta: ta.length == words.length ? ta[i] : null, en: en.length == words.length ? en[i] : null),
  ];
  final (speaker, clip) = voiceOf(lesson, phrase);
  return BuildSentence(
    phrase: phrase,
    speaker: speaker,
    clip: clip,
    tiles: _scramble(tiles, words, random),
    words: words,
  );
}

/// A listen and reply question on [pair], or null when fewer than three wrong options are left. A
/// wrong option is a statement, never an answer the course gives to a question ([answers], which
/// covers every other answer to this one), and shares no word with the answer: "It's fifty rupees"
/// answers "How much is this?" as well as "It's a thousand rupees" does.
PickReply? _reply(
  Lesson lesson,
  (Line, Line) pair,
  Set<String> answers,
  Map<String, Phrase> known,
  List<Phrase> older,
  Random random,
) {
  final (heard, answer) = pair;
  final prompt = known[heard.phrase]!;
  final reply = known[answer.phrase]!;
  final words = sentenceWords(reply.si).toSet();
  bool unfit(Phrase phrase) =>
      phrase.si.contains('?') || answers.contains(phrase.id) || sentenceWords(phrase.si).any(words.contains);
  final own = {
    for (final phrase in [...lesson.phrases, for (final line in lesson.dialogue) known[line.phrase]!])
      phrase.id: phrase,
  }.values.toList();
  final chosen = [reply];
  for (final other in _candidates(own, older, random, skip: unfit)) {
    if (chosen.length == optionCount) break;
    if (!chosen.any((phrase) => _sameWords(phrase.si, other.si))) chosen.add(other);
  }
  if (chosen.length < optionCount) return null;
  final order = _order(chosen.length, random);
  return PickReply(
    phrase: reply,
    speaker: heard.speaker,
    clip: prompt.clips[lesson.cast[heard.speaker]?.voice],
    prompt: prompt,
    replier: answer.speaker,
    options: [for (final i in order) chosen[i]],
    answer: order.indexOf(0),
  );
}

/// Distractor candidates: two of this lesson's own first, the near ones a learner just met, then
/// earlier lessons', then the rest of this lesson's.
List<Phrase> _candidates(List<Phrase> own, List<Phrase> older, Random random, {required bool Function(Phrase) skip}) {
  final mine = [
    for (final phrase in own)
      if (!skip(phrase)) phrase,
  ]..shuffle(random);
  final old = [
    for (final phrase in older)
      if (!skip(phrase)) phrase,
  ]..shuffle(random);
  return [...mine.take(2), ...old, ...mine.skip(2)];
}

/// Spreads [extras] evenly through [picks], each after the picks it draws on, with another question
/// between them unless the pick came last.
List<Exercise> _arrange(List<Exercise> picks, List<Exercise> extras) {
  final out = [...picks];
  final total = picks.length + extras.length;
  for (final (i, extra) in extras.indexed) {
    var at = (i + 1) * total ~/ (extras.length + 1);
    for (final (j, exercise) in out.indexed) {
      if (exercise is PickMeaning && extra.uses(exercise.phrase.id)) at = max(at, j + 2);
    }
    out.insert(min(at, out.length), extra);
  }
  return out;
}

bool _sameMeaning(LocalText a, LocalText b) =>
    a.ta.trim() == b.ta.trim() || a.en.trim().toLowerCase() == b.en.trim().toLowerCase();

bool _sameWords(String a, String b) => sentenceWords(a).join(' ') == sentenceWords(b).join(' ');

List<int> _order(int length, Random random) => [for (var i = 0; i < length; i++) i]..shuffle(random);

/// [tiles] shuffled, never left saying [words] in order unless every word is the same.
List<Tile> _scramble(List<Tile> tiles, List<String> words, Random random) {
  final out = [...tiles]..shuffle(random);
  bool solved() => [for (final (i, tile) in out.indexed) tile.si == words[i]].every((match) => match);
  // Any sequence but a constant one differs from itself turned by one.
  if (out.length > 1 && solved()) out.add(out.removeAt(0));
  return out;
}
