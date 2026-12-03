import 'dart:async';
import 'dart:math';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:kiyo/core/audio/clip_player.dart';
import 'package:kiyo/core/content/content.dart';
import 'package:kiyo/core/feedback/feedback.dart';
import 'package:kiyo/core/progress/progress_store.dart';
import 'package:kiyo/core/speech/said_right.dart';
import 'package:kiyo/core/speech/speech_check.dart';
import 'package:kiyo/features/lesson/exercises.dart';

enum SessionStage { loading, dialogue, cards, practice, done, empty, failed }

/// What the last try at a Say question came to, when it wasn't right.
enum SayHint {
  /// Heard, but not the phrase.
  again,

  /// Nothing heard.
  nothing,
}

/// Why a session stopped asking Say questions.
enum SpeakEnd {
  /// The learner can't speak now.
  skipped,

  /// The recognizer couldn't be reached.
  offline,

  /// Speaking practice was turned off: the microphone was refused, or the phone can't recognize Sinhala.
  off,
}

/// A dialogue line with its phrase and who says it.
class DialogueLine extends Equatable {
  const DialogueLine({required this.speaker, required this.phrase});

  final CastMember speaker;
  final Phrase phrase;

  /// The line in its speaker's voice.
  Clip? get clip => phrase.clips[speaker.voice];

  @override
  List<Object?> get props => [speaker, phrase];
}

/// A clip playing and who says it; the view moves that character's mouth to it.
class Talk extends Equatable {
  const Talk({required this.speaker, required this.clip, required this.take});

  final String speaker;
  final Clip clip;

  /// Counts every play, so a replay of the same clip talks again.
  final int take;

  @override
  List<Object?> get props => [speaker, clip, take];
}

class SessionState extends Equatable {
  const SessionState({
    required this.review,
    this.stage = SessionStage.loading,
    this.lesson,
    this.letterSet,
    this.host,
    this.lines = const [],
    this.line = 0,
    this.card = 0,
    this.exercises = const [],
    this.exercise = 0,
    this.choice,
    this.placed = const [],
    this.right,
    this.talk,
    this.steps = 0,
    this.stepsDone = 0,
    this.learned = 0,
    this.streak = 0,
    this.streakBefore = 0,
    this.listening = false,
    this.tries = 0,
    this.hint,
    this.speakEnd,
    this.micAllowed = true,
  });

  /// A review of due phrases rather than a lesson.
  final bool review;
  final SessionStage stage;

  /// The lesson taught; null in a review or a letter set.
  final Lesson? lesson;

  /// The letter set taught, whose letters are the cards; null in a lesson or a review.
  final LetterSet? letterSet;

  /// The cast member who cheers when it's done.
  final String? host;
  final List<DialogueLine> lines;
  final int line;
  final int card;

  /// The questions in order; a missed one is added again at the end, once.
  final List<Exercise> exercises;
  final int exercise;

  /// The option picked in a pick or reply question.
  final int? choice;

  /// The tiles placed in a build question, as indexes into its tiles.
  final List<int> placed;

  /// Null until the answer is checked.
  final bool? right;

  /// What is being said now.
  final Talk? talk;

  /// Lines, cards and questions; a question counts once it is answered right or asked again.
  final int steps;
  final int stepsDone;

  /// Phrases learned (a lesson) or reviewed.
  final int learned;
  final int streak;

  /// The streak before this session, so the flame counts up from it.
  final int streakBefore;

  /// Speak and check: the microphone is listening.
  final bool listening;

  /// Tries at the current Say question that were heard but not right.
  final int tries;
  final SayHint? hint;

  /// Set once the session stops asking Say questions; those left are passed over.
  final SpeakEnd? speakEnd;

  /// Whether the microphone was allowed by the time practice could ask for it; until then a Say question says
  /// where the voice goes.
  final bool micAllowed;

  double get progress => steps == 0 ? 0 : stepsDone / steps;

  DialogueLine get currentLine => lines[line];

  /// The cards before practice: the lesson's phrases, or the set's letters.
  int get cardCount => letterSet?.letters.length ?? lesson?.phrases.length ?? 0;

  Phrase get currentCard => lesson!.phrases[card];

  LetterItem get currentLetter => letterSet!.letters[card];

  /// A word of the set that uses the current card's letter, when one does.
  Phrase? get currentExample => exampleOf(letterSet!, currentLetter);

  Exercise get current => exercises[exercise];

  /// Whether Back has somewhere to go: an earlier line, or from the cards an earlier card or the
  /// dialogue's last line. Practice and done have no way back, so answers stay as given.
  bool get canGoBack => switch (stage) {
    SessionStage.dialogue => line > 0,
    SessionStage.cards => card > 0 || lines.isNotEmpty,
    _ => false,
  };

  /// Whether the current question has an answer to check.
  bool get answered => switch (exercises.elementAtOrNull(exercise)) {
    final BuildSentence build => placed.length == build.tiles.length,
    PickMeaning() || PickReply() || PickLetter() || ReadSign() => choice != null,
    // Said, not checked: the recognizer's answer ends it.
    SayPhrase() || null => false,
  };

  /// The question after the current one, passing over Say questions once the session has stopped asking them.
  int? get following {
    for (var i = exercise + 1; i < exercises.length; i++) {
      if (speakEnd == null || exercises[i] is! SayPhrase) return i;
    }
    return null;
  }

  static const _keep = Object();

  SessionState copyWith({
    SessionStage? stage,
    Lesson? lesson,
    LetterSet? letterSet,
    String? host,
    List<DialogueLine>? lines,
    int? line,
    int? card,
    List<Exercise>? exercises,
    int? exercise,
    Object? choice = _keep,
    List<int>? placed,
    Object? right = _keep,
    Object? talk = _keep,
    int? steps,
    int? stepsDone,
    int? learned,
    int? streak,
    int? streakBefore,
    bool? listening,
    int? tries,
    Object? hint = _keep,
    SpeakEnd? speakEnd,
    bool? micAllowed,
  }) => SessionState(
    review: review,
    stage: stage ?? this.stage,
    lesson: lesson ?? this.lesson,
    letterSet: letterSet ?? this.letterSet,
    host: host ?? this.host,
    lines: lines ?? this.lines,
    line: line ?? this.line,
    card: card ?? this.card,
    exercises: exercises ?? this.exercises,
    exercise: exercise ?? this.exercise,
    choice: identical(choice, _keep) ? this.choice : choice as int?,
    placed: placed ?? this.placed,
    right: identical(right, _keep) ? this.right : right as bool?,
    talk: identical(talk, _keep) ? this.talk : talk as Talk?,
    steps: steps ?? this.steps,
    stepsDone: stepsDone ?? this.stepsDone,
    learned: learned ?? this.learned,
    streak: streak ?? this.streak,
    streakBefore: streakBefore ?? this.streakBefore,
    listening: listening ?? this.listening,
    tries: tries ?? this.tries,
    hint: identical(hint, _keep) ? this.hint : hint as SayHint?,
    speakEnd: speakEnd ?? this.speakEnd,
    micAllowed: micAllowed ?? this.micAllowed,
  );

  @override
  List<Object?> get props => [
    review,
    stage,
    lesson,
    letterSet,
    host,
    lines,
    line,
    card,
    exercises,
    exercise,
    choice,
    placed,
    right,
    talk,
    steps,
    stepsDone,
    learned,
    streak,
    streakBefore,
    listening,
    tries,
    hint,
    speakEnd,
    micAllowed,
  ];
}

/// Runs one session. A lesson: the dialogue, the phrase cards, practice, done. A letter set: a card
/// per letter, practice, done. A review: practice on the phrases due, then done. Each answer rates its
/// phrase right away; finishing marks the lesson or set done and records the session.
///
/// It plays every clip and every feedback cue itself (tap for a card turned or a tile placed, right or
/// wrong at a check, done at the end, and a sentence built or a sign read right said back once), so
/// views only call it and draw its state.
class SessionCubit extends Cubit<SessionState> {
  SessionCubit.lesson({
    required String this._lessonId,
    required this._content,
    required this._progress,
    required this._player,
    this._feedback,
    this._speech,
    DateTime Function()? now,
    int? seed,
  }) : _setId = null,
       _now = now ?? DateTime.now,
       _random = Random(seed ?? Random().nextInt(1 << 32)),
       super(const SessionState(review: false));

  SessionCubit.letters({
    required String this._setId,
    required this._content,
    required this._progress,
    required this._player,
    this._feedback,
    DateTime Function()? now,
    int? seed,
  }) : _lessonId = null,
       _speech = null,
       _now = now ?? DateTime.now,
       _random = Random(seed ?? Random().nextInt(1 << 32)),
       super(const SessionState(review: false));

  SessionCubit.review({
    required this._content,
    required this._progress,
    required this._player,
    this._feedback,
    DateTime Function()? now,
    int? seed,
  }) : _lessonId = null,
       _setId = null,
       _speech = null,
       _now = now ?? DateTime.now,
       _random = Random(seed ?? Random().nextInt(1 << 32)),
       super(const SessionState(review: true));

  /// The slow button's speed.
  static const slow = 0.75;

  /// The most phrases one review takes on.
  static const reviewLimit = 20;

  /// How long after a sentence built or a sign read right it is said back: the right cue has finished by then.
  static const sayBackAfter = Duration(milliseconds: 450);

  /// Tries at a Say question before it ends unrated.
  static const sayTries = 3;

  final String? _lessonId;
  final String? _setId;
  final ContentRepository _content;
  final ProgressStore _progress;
  final ClipPlayer _player;
  final FeedbackPlayer? _feedback;

  /// Speak and check, in a lesson whose page passes it.
  final SpeechCheck? _speech;
  final DateTime Function() _now;
  final Random _random;
  int _take = 0;
  bool _finishing = false;
  Timer? _sayBack;
  bool _closing = false;
  final _level = ValueNotifier<double>(0);

  /// The voice's loudness, 0 to 1, while the microphone listens.
  ValueListenable<double> get level => _level;

  /// Each question's last rating, by where it was first asked: a retry's answer replaces the miss.
  final _finals = <int, Rating>{};

  /// Where each retry was first asked.
  final _firstAsked = <int, int>{};

  Future<void> start() async {
    try {
      if (state.review) {
        await _startReview();
      } else if (_setId case final id?) {
        await _startLetters(id);
      } else {
        await _startLesson(_lessonId!);
      }
    } catch (error, stack) {
      if (isClosed) return;
      addError(error, stack);
      emit(state.copyWith(stage: SessionStage.failed));
    }
  }

  Future<void> _startLesson(String id) async {
    // Asked first, so the network check runs while the lesson loads.
    final speaking = _speaking();
    final lesson = await _content.lesson(id);
    final course = await _content.course();
    final earlier = [
      for (final entry in course.lessons)
        if (entry.order < lesson.order) await _content.lesson(entry.id),
    ];
    final known = {
      for (final phrase in [for (final before in earlier) ...before.phrases, ...lesson.phrases]) phrase.id: phrase,
    };
    final lines = [
      for (final line in lesson.dialogue)
        DialogueLine(
          speaker: lesson.cast[line.speaker]!,
          phrase: known[line.phrase] ?? await _content.phrase(line.phrase),
        ),
    ];
    final (finished, others) = await _setsByDone(course);
    final signs = finished.isEmpty ? const <Sign>[] : await _signs();
    final speak = await speaking;
    final exercises = lessonPractice(
      lesson,
      earlier: earlier,
      finished: finished,
      others: others,
      signs: signs,
      speak: speak.offered,
      random: _random,
    );
    if (isClosed) return;
    final ready = state.copyWith(
      lesson: lesson,
      host: lesson.narrator,
      lines: lines,
      exercises: exercises,
      steps: lines.length + lesson.phrases.length + exercises.length,
      learned: lesson.phrases.length,
      micAllowed: speak.allowed,
    );
    if (lines.isEmpty) return _toCards(ready);
    _show(ready.copyWith(stage: SessionStage.dialogue, line: 0));
  }

  Future<void> _startReview() async {
    final ids = await _progress.duePhrases(_now(), limit: reviewLimit);
    final due = <Phrase>[];
    for (final id in ids) {
      try {
        due.add(await _content.phrase(id));
      } catch (_) {
        // A phrase no longer in the course just drops out of the review.
      }
    }
    if (isClosed) return;
    if (due.isEmpty) return emit(state.copyWith(stage: SessionStage.empty));
    final course = await _content.course();
    final orders = {for (final entry in course.lessons) entry.id: entry.order};
    // From the first lesson at least: its narrator says the sign words back.
    final last = due.map((phrase) => orders[phrase.lessonId] ?? 0).fold(course.lessons.first.order, max);
    final lessons = [
      for (final entry in course.lessons)
        if (entry.order <= last) await _content.lesson(entry.id),
    ];
    final setIds = _setIds(course);
    // Every set, once a word is due: later sets' words fill up the options of early ones.
    final words = due.any((phrase) => setIds.contains(phrase.lessonId));
    final sets = words ? await _loadSets(setIds) : const <LetterSet>[];
    final signs = words ? await _signs() : const <Sign>[];
    final exercises = reviewPractice(due, lessons: lessons, sets: sets, signs: signs, random: _random);
    if (isClosed) return;
    if (exercises.isEmpty) return emit(state.copyWith(stage: SessionStage.empty));
    final first = lessons.where((lesson) => lesson.id == exercises.first.phrase.lessonId).firstOrNull;
    _show(
      state.copyWith(
        stage: SessionStage.practice,
        host: (first ?? lessons.first).narrator,
        exercises: exercises,
        exercise: 0,
        steps: exercises.length,
        learned: exercises.length,
      ),
    );
  }

  Future<void> _startLetters(String id) async {
    final set = await _content.letterSet(id);
    final course = await _content.course();
    final setIds = _setIds(course);
    final at = setIds.indexOf(id);
    final earlier = await _loadSets(setIds.take(max(0, at)));
    final later = await _loadSets(setIds.skip(at + 1));
    final signs = set.words.isEmpty ? const <Sign>[] : await _signs();
    // Sign words are voiced by the narrator, who reads every lesson's cards.
    final first = await _content.lesson(course.lessons.first.id);
    final narrator = first.cast[first.narrator]!;
    final exercises = letterPractice(
      set,
      earlier: earlier,
      later: later,
      signs: signs,
      narrator: narrator,
      random: _random,
    );
    if (isClosed) return;
    return _toCards(
      state.copyWith(
        letterSet: set,
        host: narrator.id,
        exercises: exercises,
        steps: set.letters.length + exercises.length,
        learned: set.letters.length,
      ),
    );
  }

  /// Whether this lesson asks Say questions, and whether the microphone is allowed already.
  Future<({bool offered, bool allowed})> _speaking() async {
    const none = (offered: false, allowed: true);
    final speech = _speech;
    if (speech == null) return none;
    try {
      if (!await speech.offered()) return none;
      return (offered: true, allowed: await speech.allowed());
    } on Exception {
      return none;
    }
  }

  /// The letter sets the learner has finished, whose words come back in lessons, and the others, which
  /// fill up those words' options; both in path order, and none before a set is finished.
  Future<(List<LetterSet>, List<LetterSet>)> _setsByDone(Course course) async {
    final ids = _setIds(course);
    final done = ids.isEmpty ? const <String>{} : await _progress.completedLessons();
    if (!ids.any(done.contains)) return (const <LetterSet>[], const <LetterSet>[]);
    return (await _loadSets(ids.where(done.contains)), await _loadSets(ids.where((id) => !done.contains(id))));
  }

  /// The letter sets [ids] that can be read.
  Future<List<LetterSet>> _loadSets(Iterable<String> ids) async {
    final sets = <LetterSet>[];
    for (final id in ids) {
      try {
        sets.add(await _content.letterSet(id));
      } catch (_) {
        // Left out: a set that can't be read only narrows the options.
      }
    }
    return sets;
  }

  /// Every board; none when they can't be read, and the words are drawn on plain notices.
  Future<List<Sign>> _signs() async {
    try {
      return await _content.signs();
    } catch (_) {
      return const [];
    }
  }

  /// Plays what is on screen again: the line, the card or the question; [slowly] at [slow].
  void play({bool slowly = false}) {
    // The microphone would hear it.
    if (state.listening) return;
    if (state.stage case SessionStage.dialogue || SessionStage.cards || SessionStage.practice) {
      _show(state, slowly: slowly);
    }
  }

  /// Continue: the next line, card or question, then done.
  Future<void> next() async {
    final s = state;
    switch (s.stage) {
      case SessionStage.dialogue:
        final passed = s.copyWith(stepsDone: s.stepsDone + 1);
        if (s.line + 1 < s.lines.length) return _show(passed.copyWith(line: s.line + 1));
        return _toCards(passed);
      case SessionStage.cards:
        final passed = s.copyWith(stepsDone: s.stepsDone + 1);
        if (s.card + 1 < s.cardCount) {
          _cue(Cue.tap);
          return _show(passed.copyWith(card: s.card + 1));
        }
        return _toPractice(passed);
      case SessionStage.practice when s.right != null:
        _sayBack?.cancel();
        if (s.following case final next?) return _show(_asking(s, next));
        return _finish();
      default:
        return;
    }
  }

  /// Back: the line or card before, said again; from the first card, the dialogue's last line. It
  /// only moves through what was shown, so nothing is recorded.
  void back() {
    final s = state;
    if (!s.canGoBack) return;
    final undone = s.copyWith(stepsDone: s.stepsDone - 1);
    switch (s.stage) {
      case SessionStage.dialogue:
        _show(undone.copyWith(line: s.line - 1));
      case SessionStage.cards when s.card > 0:
        _cue(Cue.tap);
        _show(undone.copyWith(card: s.card - 1));
      default:
        _show(undone.copyWith(stage: SessionStage.dialogue, line: s.lines.length - 1));
    }
  }

  /// Picks option [index] of a pick or reply question.
  void choose(int index) {
    if (state.stage != SessionStage.practice || state.right != null) return;
    emit(state.copyWith(choice: index));
  }

  /// Moves tile [tile] of a build question to the end of the sentence.
  void place(int tile) {
    if (state.stage != SessionStage.practice || state.right != null || state.placed.contains(tile)) return;
    _cue(Cue.tap);
    emit(state.copyWith(placed: [...state.placed, tile]));
  }

  /// Takes the tile at [slot] of the sentence back.
  void remove(int slot) {
    if (state.stage != SessionStage.practice || state.right != null || slot >= state.placed.length) return;
    emit(state.copyWith(placed: [...state.placed]..removeAt(slot)));
  }

  /// Checks the answer and rates its phrase: right first time good, right on the second try hard,
  /// a miss again. A first miss comes back once at the end.
  Future<void> check() async {
    final s = state;
    if (s.stage != SessionStage.practice || s.right != null || !s.answered) return;
    final question = s.current;
    final right = switch (question) {
      final BuildSentence build => build.isRight(s.placed),
      final PickMeaning pick => s.choice == pick.answer,
      final PickReply reply => s.choice == reply.answer,
      final PickLetter pick => s.choice == pick.answer,
      final ReadSign read => s.choice == read.answer,
      SayPhrase() => null,
    };
    if (right == null) return;
    final rating = !right
        ? Rating.again
        : question.retry
        ? Rating.hard
        : Rating.good;
    emit(
      s.copyWith(
        right: right,
        exercises: right || question.retry ? null : [...s.exercises, question.again(_random)],
        stepsDone: right || question.retry ? s.stepsDone + 1 : null,
      ),
    );
    final first = _firstAsked[s.exercise] ?? s.exercise;
    _finals[first] = rating;
    if (!right && !question.retry) _firstAsked[s.exercises.length] = first;
    _cue(right ? Cue.right : Cue.wrong);
    if (right && (question is BuildSentence || question is ReadSign)) _sayBackLater(s.exercise);
    await _progress.review(question.phrase.id, rating, _now());
  }

  /// Speak and check: listens for a try at the current Say question, or, while listening, stops and judges what
  /// was heard so far. A right try rates the phrase good; misses don't rate it, and the third ends the question.
  /// A lost connection passes the session's Say questions; a refused microphone also turns speaking off.
  Future<void> speak() async {
    final s = state;
    final speech = _speech;
    if (speech == null || s.stage != SessionStage.practice || s.right != null) return;
    final question = s.current;
    if (question is! SayPhrase) return;
    if (s.listening) return speech.stop();
    _sayBack?.cancel();
    unawaited(_player.stop().onError<Object>((_, _) {}));
    emit(s.copyWith(listening: true, hint: null, talk: null));
    final hearing = await speech.listen(
      onLevel: (value) {
        if (!isClosed) _level.value = value;
      },
    );
    if (isClosed) return;
    _level.value = 0;
    final now = state;
    // Can't speak now ended this try already.
    if (now.stage != SessionStage.practice || now.exercise != s.exercise || !now.listening) return;
    switch (hearing) {
      case Heard(:final guesses):
        await _said(now, right: saidRight(question.phrase.si, guesses));
      case HeardNothing():
        emit(now.copyWith(listening: false, hint: SayHint.nothing, micAllowed: true));
      case SpeechOffline():
        await _stopSpeaking(now, SpeakEnd.offline);
      case SpeechDenied() || SpeechUnavailable():
        await speech.turnOff();
        await _stopSpeaking(now, SpeakEnd.off);
    }
  }

  /// Can't speak now: passes this Say question and the session's later ones, unrated.
  Future<void> skipSpeaking() async {
    final s = state;
    if (s.stage != SessionStage.practice || s.right != null || s.current is! SayPhrase) return;
    if (s.listening) unawaited(_speech?.cancel());
    await _stopSpeaking(s, SpeakEnd.skipped);
  }

  /// A try was heard: a right one, or the last miss, ends the question; a miss before that asks again.
  Future<void> _said(SessionState s, {required bool right}) async {
    final tries = right ? s.tries : s.tries + 1;
    if (!right && tries < sayTries) {
      return emit(s.copyWith(listening: false, tries: tries, hint: SayHint.again, micAllowed: true));
    }
    emit(
      s.copyWith(
        listening: false,
        tries: tries,
        hint: null,
        micAllowed: true,
        right: right,
        stepsDone: s.stepsDone + 1,
      ),
    );
    _cue(right ? Cue.right : Cue.wrong);
    if (right) await _progress.review(s.current.phrase.id, Rating.good, _now());
  }

  /// Stops asking Say questions in this session: the current one passes, and the later ones drop out of the count.
  Future<void> _stopSpeaking(SessionState s, SpeakEnd end) async {
    final later = s.exercises.skip(s.exercise + 1).whereType<SayPhrase>().length;
    final passed = s.copyWith(
      listening: false,
      hint: null,
      speakEnd: end,
      steps: s.steps - later,
      stepsDone: s.stepsDone + 1,
    );
    if (passed.following case final next?) return _show(_asking(passed, next));
    emit(passed);
    return _finish();
  }

  /// [s] moved on to question [next], unanswered.
  SessionState _asking(SessionState s, int next) =>
      s.copyWith(exercise: next, choice: null, placed: const [], right: null, tries: 0, hint: null);

  /// The rating each [taught] phrase's first card gets: the worst final answer among its questions, so a
  /// phrase still missed at the end comes back soonest, one right only after a miss sooner than the rest.
  Map<String, Rating> _firstRatings(Set<String> taught) {
    final worst = <String, Rating>{};
    for (final MapEntry(key: at, value: rating) in _finals.entries) {
      final phrase = state.exercises[at].phrase.id;
      if (!taught.contains(phrase)) continue;
      if (worst[phrase] case final before? when before.index <= rating.index) continue;
      worst[phrase] = rating;
    }
    return worst;
  }

  /// Says the sentence just built, or the sign just read, right once more, [sayBackAfter] the check,
  /// unless the learner has moved on or played something meanwhile.
  void _sayBackLater(int exercise) {
    final take = _take;
    _sayBack?.cancel();
    _sayBack = Timer(sayBackAfter, () {
      final s = state;
      if (isClosed || s.stage != SessionStage.practice || s.exercise != exercise || _take != take) return;
      _show(s);
    });
  }

  Future<void> _toCards(SessionState s) async {
    if (s.cardCount == 0) return _toPractice(s);
    _show(s.copyWith(stage: SessionStage.cards, card: 0));
  }

  Future<void> _toPractice(SessionState s) async {
    if (s.exercises.isEmpty) {
      emit(s.copyWith(talk: null));
      return _finish();
    }
    _show(s.copyWith(stage: SessionStage.practice, exercise: 0, choice: null, placed: const [], right: null));
  }

  Future<void> _finish() async {
    if (_finishing) return;
    _finishing = true;
    final at = _now();
    // A set's words get their review cards like a lesson's phrases.
    final (done, phrases) = switch ((state.lesson, state.letterSet)) {
      (final lesson?, _) => (lesson.id, lesson.phrases),
      (_, final set?) => (set.id, set.words),
      _ => (null, const <Phrase>[]),
    };
    if (done != null) {
      final taught = [for (final phrase in phrases) phrase.id];
      await _progress.completeLesson(done, taught, at, ratings: _firstRatings(taught.toSet()));
    }
    final before = await _progress.streak(at);
    await _progress.recordSession(at);
    final after = await _progress.streak(at);
    if (isClosed) return;
    emit(state.copyWith(stage: SessionStage.done, talk: null, streak: after, streakBefore: before));
    _cue(Cue.done);
  }

  /// Emits [next] with its line, card or question being said, and plays it.
  void _show(SessionState next, {bool slowly = false}) {
    final (speaker, clip) = switch (next.stage) {
      SessionStage.dialogue => (next.currentLine.speaker.id, next.currentLine.clip),
      // Letters have no clips.
      SessionStage.cards when next.letterSet != null => ('', null),
      SessionStage.cards => narrationOf(next.lesson!, next.currentCard),
      // A sign is read before it is heard: its word is said only once the answer is checked.
      SessionStage.practice when next.current is ReadSign && next.right == null => (next.current.speaker, null),
      SessionStage.practice => (next.current.speaker, next.current.clip),
      _ => ('', null),
    };
    if (clip == null) return emit(next.copyWith(talk: null));
    emit(
      next.copyWith(
        talk: Talk(speaker: speaker, clip: clip, take: ++_take),
      ),
    );
    // A clip that fails to play leaves the lesson going without it.
    unawaited(_player.play(clip, speed: slowly ? slow : 1).onError<Object>((_, _) {}));
  }

  void _cue(Cue cue) {
    if (_feedback case final feedback?) unawaited(feedback.play(cue));
  }

  @override
  Future<void> close() async {
    // A cubit may be closed twice (its page and a test both do); the level is disposed once.
    final first = !_closing;
    _closing = true;
    _sayBack?.cancel();
    if (first && state.listening) unawaited(_speech?.cancel());
    unawaited(_player.stop().onError<Object>((_, _) {}));
    await super.close();
    if (first) _level.dispose();
  }
}

/// The letter sets' ids in the order the course path walks them.
List<String> _setIds(Course course) => [
  for (final item in course.path)
    if (item.kind == PathKind.letters) item.id,
];
