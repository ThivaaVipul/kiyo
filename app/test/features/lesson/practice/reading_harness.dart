import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/core/content/content.dart';
import 'package:kiyo/core/feedback/feedback.dart';
import 'package:kiyo/features/lesson/cubit/session_cubit.dart';
import 'package:kiyo/features/lesson/exercises.dart';

import '../../../support/core_fakes.dart';
import '../../../support/fakes.dart';
import '../../signs/reading_samples.dart';
import '../session_helpers.dart';

/// The packed lessons with the sample letter set placed after the first and the sample boards: no letter set is
/// packed yet, and these sessions need one whose letters and boards the tests know.
class SampleContent implements ContentRepository {
  SampleContent({this.set = sampleLetterSet, this.boards = sampleBoards});

  final LetterSet set;
  final List<Sign> boards;
  final _packed = AssetContentRepository();

  @override
  Future<Course> course() async {
    final packed = await _packed.course();
    return Course(
      packed.lessons,
      letterSets: [
        LetterSetEntry(id: set.id, title: set.title, letterCount: set.letters.length, wordCount: set.words.length),
      ],
      path: [
        for (final (i, lesson) in packed.lessons.indexed) ...[
          PathItem(PathKind.lesson, lesson.id),
          if (i == 0) PathItem(PathKind.letters, set.id),
        ],
      ],
    );
  }

  @override
  Future<Lesson> lesson(String id) => _packed.lesson(id);

  @override
  Future<LetterSet> letterSet(String id) async => id == set.id ? set : throw StateError('No letter set $id');

  @override
  Future<List<Sign>> signs() async => boards;

  @override
  Future<Phrase> phrase(String id) async =>
      set.words.where((word) => word.id == id).firstOrNull ?? await _packed.phrase(id);
}

/// A real letter set session over [SampleContent], with in-memory progress, a fake clip player and feedback sounds
/// that only count their plays.
class Reading {
  Reading({this.seed = 1});

  final int seed;
  final progress = FakeProgressStore();
  final clips = FakeClipPlayer();
  final sounds = <FakeSound>[];

  late final SessionCubit cubit = SessionCubit.letters(
    setId: sampleSet,
    content: SampleContent(),
    progress: progress,
    player: clips,
    feedback: FeedbackPlayer(
      settings: FakeSettingsStore(vibration: false),
      newSound: () {
        final sound = FakeSound();
        sounds.add(sound);
        return sound;
      },
    ),
    now: () => DateTime(2026, 12, 2, 9),
    seed: seed,
  );

  SessionState get state => cubit.state;

  /// How often [cue]'s sound has played.
  int plays(Cue cue) => sounds.where((sound) => sound.asset == cue.asset).fold(0, (sum, sound) => sum + sound.plays);

  /// Opens the set, the lessons read for real, and continues through its letter cards.
  Future<void> open(WidgetTester tester) async {
    addTearDown(cubit.close);
    await tester.runAsync(cubit.start);
    await skipToPractice(cubit);
  }

  /// Answers right and continues until the question is a [T] that passes [where].
  Future<T> reach<T extends Exercise>({bool Function(T question)? where}) async {
    while (true) {
      final question = state.current;
      if (question is T && (where == null || where(question))) return question;
      await answer(cubit, right: true);
      await cubit.next();
    }
  }
}
