import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:kiyo/core/content/content.dart';
import 'package:kiyo/core/progress/progress_store.dart';
import 'package:kiyo/core/settings/settings_store.dart';

enum LessonStatus { done, open, locked }

/// A lesson or a letter set on the course path, as Home draws it.
class PathStop extends Equatable {
  const PathStop({
    required this.kind,
    required this.id,
    required this.title,
    required this.unit,
    required this.number,
    required this.count,
    this.letter,
  });

  final PathKind kind;
  final String id;
  final LocalText title;

  /// The unit it is drawn in: a lesson's own; a letter set's, the unit of the lesson before it.
  final String unit;

  /// A lesson's order, or a set's place among the letter sets.
  final int number;

  /// The phrases a lesson teaches, or a set's letters.
  final int count;

  /// A letter set's first letter, which its node shows; null for a lesson.
  final String? letter;

  @override
  List<Object?> get props => [kind, id, title, unit, number, count, letter];
}

sealed class HomeState extends Equatable {
  const HomeState();

  @override
  List<Object?> get props => [];
}

class HomeLoading extends HomeState {
  const HomeLoading();
}

/// The course or the progress could not be read.
class HomeFailed extends HomeState {
  const HomeFailed();
}

class HomeReady extends HomeState {
  const HomeReady({
    required this.lessons,
    required this.stops,
    required this.done,
    required this.due,
    required this.streak,
    required this.today,
    required this.goal,
  });

  /// Every lesson, in course order.
  final List<LessonEntry> lessons;

  /// The course path: its lessons and letter sets in order.
  final List<PathStop> stops;

  /// The ids of finished lessons and letter sets.
  final Set<String> done;

  /// Phrases due for review, as many as one review session takes.
  final int due;

  /// Days in a row with a session.
  final int streak;

  /// Sessions finished today.
  final int today;

  /// Sessions a day that fill the goal ring.
  final int goal;

  /// The first stop is always open; each next one opens when the one before is done.
  LessonStatus statusOf(int index) {
    if (done.contains(stops[index].id)) return LessonStatus.done;
    return index == 0 || done.contains(stops[index - 1].id) ? LessonStatus.open : LessonStatus.locked;
  }

  /// The first open stop not done yet; null once every stop is done.
  int? get next {
    for (var i = 0; i < stops.length; i++) {
      if (statusOf(i) == LessonStatus.open) return i;
    }
    return null;
  }

  /// Each unit's stops as indices into [stops], units in course order.
  List<List<int>> get units {
    final units = <String, List<int>>{};
    for (final (i, stop) in stops.indexed) {
      (units[stop.unit] ??= []).add(i);
    }
    return [...units.values];
  }

  @override
  List<Object?> get props => [lessons, stops, done, due, streak, today, goal];
}

/// What Home shows: the course path with each lesson's and letter set's state, the reviews that are due, the streak
/// and today's goal. Reloads after every progress change and whenever Home asks (back on top, or the app resumed).
class HomeCubit extends Cubit<HomeState> {
  HomeCubit({required this._content, required this._progress, required this._settings, DateTime Function()? now})
    : _now = now ?? DateTime.now,
      super(const HomeLoading()) {
    _changes = _progress.changes.listen((_) => refresh());
  }

  final ContentRepository _content;
  final ProgressStore _progress;
  final SettingsStore _settings;
  final DateTime Function() _now;
  late final StreamSubscription<void> _changes;
  int _generation = 0;

  Future<void> refresh() async {
    // Changes can come in bursts; only the latest read may show.
    final generation = ++_generation;
    final now = _now();
    try {
      final course = await _content.course();
      final stops = await _stops(course);
      final done = await _progress.completedLessons();
      final due = await _progress.duePhrases(now);
      final streak = await _progress.streak(now);
      final day = await _progress.day(now);
      if (isClosed || generation != _generation) return;
      emit(
        HomeReady(
          lessons: course.lessons,
          stops: stops,
          done: done,
          due: due.length,
          streak: streak,
          today: day.sessions,
          goal: _settings.dailyGoal,
        ),
      );
    } on Exception {
      // A failed reload keeps what is already on screen.
      if (!isClosed && generation == _generation && state is! HomeReady) emit(const HomeFailed());
    }
  }

  /// The course path's stops; an item the course doesn't list is left out.
  Future<List<PathStop>> _stops(Course course) async {
    final lessons = {for (final lesson in course.lessons) lesson.id: lesson};
    final sets = {for (final set in course.letterSets) set.id: set};
    // A set ahead of every lesson joins the first unit.
    var unit = course.lessons.firstOrNull?.unit ?? '';
    var number = 0;
    final stops = <PathStop>[];
    for (final item in course.path) {
      if (item.kind == PathKind.lesson) {
        final lesson = lessons[item.id];
        if (lesson == null) continue;
        unit = lesson.unit;
        stops.add(
          PathStop(
            kind: item.kind,
            id: lesson.id,
            title: lesson.title,
            unit: unit,
            number: lesson.order,
            count: lesson.phraseCount,
          ),
        );
      } else {
        final set = sets[item.id];
        if (set == null) continue;
        stops.add(
          PathStop(
            kind: item.kind,
            id: set.id,
            title: set.title,
            unit: unit,
            number: ++number,
            count: set.letterCount,
            letter: await _firstLetter(set.id),
          ),
        );
      }
    }
    return stops;
  }

  /// A set's first letter; null when the set can't be read, and its node shows the play sign.
  Future<String?> _firstLetter(String id) async {
    try {
      return (await _content.letterSet(id)).letters.firstOrNull?.si;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> close() async {
    await _changes.cancel();
    return super.close();
  }
}
