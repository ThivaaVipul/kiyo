import 'package:drift/drift.dart';

part 'progress_database.g.dart';

/// Lessons the learner has finished.
class FinishedLessons extends Table {
  TextColumn get lesson => text()();
  DateTimeColumn get at => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {lesson};
}

/// One FSRS card per taught phrase, field for field as package:fsrs keeps it.
@TableIndex(name: 'phrase_cards_due', columns: {#due})
class PhraseCards extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get phrase => text().unique()();
  IntColumn get state => integer()();
  IntColumn get step => integer().nullable()();
  RealColumn get stability => real().nullable()();
  RealColumn get difficulty => real().nullable()();
  DateTimeColumn get due => dateTime()();
  DateTimeColumn get lastReview => dateTime().nullable()();
}

/// Every practice answer, kept as FSRS's review log so the schedule can be tuned to the learner later.
@TableIndex(name: 'reviews_day', columns: {#day})
class Reviews extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get phrase => text()();

  /// FSRS's rating value: 1 again, 2 hard, 3 good, 4 easy.
  IntColumn get rating => integer()();
  DateTimeColumn get at => dateTime()();

  /// The local calendar day it happened on, as days since 1970-01-01.
  IntColumn get day => integer()();
}

/// Finished lesson and review sessions.
@TableIndex(name: 'sessions_day', columns: {#day})
class Sessions extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get at => dateTime()();

  /// As [Reviews.day].
  IntColumn get day => integer()();
}

@DriftDatabase(tables: [FinishedLessons, PhraseCards, Reviews, Sessions])
class ProgressDatabase extends _$ProgressDatabase {
  ProgressDatabase(super.e);

  @override
  int get schemaVersion => 1;
}
