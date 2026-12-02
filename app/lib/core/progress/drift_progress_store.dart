import 'dart:async';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/foundation.dart';
import 'package:fsrs/fsrs.dart' as fsrs;

import 'package:kiyo/core/progress/progress_database.dart';
import 'package:kiyo/core/progress/progress_store.dart';

/// Progress in a drift (SQLite) database, with FSRS scheduling each phrase's reviews.
class DriftProgressStore implements ProgressStore {
  DriftProgressStore._(this._db);

  /// `progress.sqlite` in the app's documents folder, which Android's backup includes. Opens on first use.
  DriftProgressStore.open() : this._(ProgressDatabase(driftDatabase(name: 'progress')));

  /// An empty database in memory.
  @visibleForTesting
  DriftProgressStore.memory() : this._(ProgressDatabase(NativeDatabase.memory()));

  final ProgressDatabase _db;

  // A lesson's own practice is the learning step, so finishing it sends its phrases straight to review.
  final _scheduler = fsrs.Scheduler(learningSteps: const []);
  final _changes = StreamController<void>.broadcast();

  @override
  Future<Set<String>> completedLessons() async {
    final rows = await _db.select(_db.finishedLessons).get();
    return {for (final row in rows) row.lesson};
  }

  @override
  Future<void> completeLesson(
    String lessonId,
    List<String> phraseIds,
    DateTime at, {
    Map<String, Rating> ratings = const {},
  }) async {
    await _db.transaction(() async {
      await _db
          .into(_db.finishedLessons)
          .insert(
            FinishedLessonsCompanion.insert(lesson: lessonId, at: at),
            mode: InsertMode.insertOrIgnore,
          );
      for (final phrase in phraseIds) {
        final grade = _grade(ratings[phrase] ?? Rating.good);
        // A phrase that has a card already (a lesson done again) keeps its schedule.
        await _db.into(_db.phraseCards).insert(_row(phrase, _rate(null, grade, at)), mode: InsertMode.insertOrIgnore);
      }
    });
    _changes.add(null);
  }

  @override
  Future<void> review(String phraseId, Rating rating, DateTime at) async {
    final grade = _grade(rating);
    await _db.transaction(() async {
      final card = await (_db.select(_db.phraseCards)..where((c) => c.phrase.equals(phraseId))).getSingleOrNull();
      // A phrase gets its card when its lesson is finished; an answer before that is only logged.
      if (card != null) {
        await (_db.update(
          _db.phraseCards,
        )..where((c) => c.id.equals(card.id))).write(_row(phraseId, _rate(card, grade, at)));
      }
      await _db
          .into(_db.reviews)
          .insert(ReviewsCompanion.insert(phrase: phraseId, rating: grade.value, at: at, day: _localDay(at)));
    });
    _changes.add(null);
  }

  @override
  Future<List<String>> duePhrases(DateTime now, {int limit = 20}) async {
    // SQLite reads a negative limit as no limit.
    if (limit <= 0) return const [];
    final query = _db.select(_db.phraseCards)
      ..where((c) => c.due.isSmallerOrEqualValue(now))
      // Teaching order breaks ties.
      ..orderBy([(c) => OrderingTerm(expression: c.due), (c) => OrderingTerm(expression: c.id)])
      ..limit(limit);
    return query.map((card) => card.phrase).get();
  }

  @override
  Future<void> recordSession(DateTime at) async {
    await _db.into(_db.sessions).insert(SessionsCompanion.insert(at: at, day: _localDay(at)));
    _changes.add(null);
  }

  @override
  Future<int> streak(DateTime today) async {
    final last = _localDay(today);
    final query = _db.selectOnly(_db.sessions, distinct: true)
      ..addColumns([_db.sessions.day])
      ..where(_db.sessions.day.isSmallerOrEqualValue(last));
    final days = {for (final row in await query.get()) row.read(_db.sessions.day)!};
    var day = days.contains(last) ? last : last - 1;
    var count = 0;
    while (days.contains(day)) {
      count++;
      day--;
    }
    return count;
  }

  @override
  Future<DayStats> day(DateTime day) async {
    final local = _localDay(day);
    final sessions = _db.sessions.id.count();
    final phrases = _db.reviews.phrase.count(distinct: true);
    final sessionRow =
        await (_db.selectOnly(_db.sessions)
              ..addColumns([sessions])
              ..where(_db.sessions.day.equals(local)))
            .getSingle();
    final reviewRow =
        await (_db.selectOnly(_db.reviews)
              ..addColumns([phrases])
              ..where(_db.reviews.day.equals(local)))
            .getSingle();
    return DayStats(sessions: sessionRow.read(sessions)!, reviews: reviewRow.read(phrases)!);
  }

  @override
  Stream<void> get changes => _changes.stream;

  Future<void> close() async {
    await _changes.close();
    await _db.close();
  }

  /// [card] after an answer at [at]; a new card when null. FSRS works in UTC.
  fsrs.Card _rate(PhraseCard? card, fsrs.Rating grade, DateTime at) {
    final utc = at.toUtc();
    final current = card == null
        ? fsrs.Card(cardId: 0, due: utc)
        : fsrs.Card(
            cardId: card.id,
            state: fsrs.State.fromValue(card.state),
            step: card.step,
            stability: card.stability,
            difficulty: card.difficulty,
            due: card.due.toUtc(),
            lastReview: card.lastReview?.toUtc(),
          );
    return _scheduler.reviewCard(current, grade, reviewDateTime: utc).card;
  }

  static PhraseCardsCompanion _row(String phrase, fsrs.Card card) => PhraseCardsCompanion.insert(
    phrase: phrase,
    state: card.state.value,
    step: Value(card.step),
    stability: Value(card.stability),
    difficulty: Value(card.difficulty),
    due: card.due,
    lastReview: Value(card.lastReview),
  );

  static fsrs.Rating _grade(Rating rating) => switch (rating) {
    Rating.again => fsrs.Rating.again,
    Rating.hard => fsrs.Rating.hard,
    Rating.good => fsrs.Rating.good,
    Rating.easy => fsrs.Rating.easy,
  };

  /// [t]'s local calendar day as days since 1970-01-01, so zone offsets and summer time never split a day.
  static int _localDay(DateTime t) {
    final local = t.toLocal();
    return DateTime.utc(local.year, local.month, local.day).millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;
  }
}
