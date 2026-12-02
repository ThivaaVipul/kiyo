import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:kiyo/core/content/content.dart';
import 'package:kiyo/core/progress/progress_store.dart';
import 'package:kiyo/core/settings/settings_store.dart';

enum LessonStatus { done, open, locked }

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
    required this.done,
    required this.due,
    required this.streak,
    required this.today,
    required this.goal,
  });

  /// Every lesson, in course order.
  final List<LessonEntry> lessons;

  /// The ids of finished lessons.
  final Set<String> done;

  /// Phrases due for review, as many as one review session takes.
  final int due;

  /// Days in a row with a session.
  final int streak;

  /// Sessions finished today.
  final int today;

  /// Sessions a day that fill the goal ring.
  final int goal;

  /// Lesson 1 is always open; each next lesson opens when the one before is done.
  LessonStatus statusOf(int index) {
    if (done.contains(lessons[index].id)) return LessonStatus.done;
    return index == 0 || done.contains(lessons[index - 1].id) ? LessonStatus.open : LessonStatus.locked;
  }

  /// The first open lesson not done yet; null once every lesson is done.
  int? get next {
    for (var i = 0; i < lessons.length; i++) {
      if (statusOf(i) == LessonStatus.open) return i;
    }
    return null;
  }

  /// Each unit's lessons as indices into [lessons], units in course order.
  List<List<int>> get units {
    final units = <String, List<int>>{};
    for (final (i, lesson) in lessons.indexed) {
      (units[lesson.unit] ??= []).add(i);
    }
    return [...units.values];
  }

  @override
  List<Object?> get props => [lessons, done, due, streak, today, goal];
}

/// What Home shows: the course with each lesson's state, the reviews that are due, the streak and today's goal.
/// Reloads after every progress change and whenever Home asks (back on top, or the app resumed).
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
      final done = await _progress.completedLessons();
      final due = await _progress.duePhrases(now);
      final streak = await _progress.streak(now);
      final day = await _progress.day(now);
      if (isClosed || generation != _generation) return;
      emit(
        HomeReady(
          lessons: course.lessons,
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

  @override
  Future<void> close() async {
    await _changes.cancel();
    return super.close();
  }
}
