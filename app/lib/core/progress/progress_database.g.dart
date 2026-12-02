// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'progress_database.dart';

// ignore_for_file: type=lint
class $FinishedLessonsTable extends FinishedLessons with TableInfo<$FinishedLessonsTable, FinishedLesson> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FinishedLessonsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _lessonMeta = const VerificationMeta('lesson');
  @override
  late final GeneratedColumn<String> lesson = GeneratedColumn<String>(
    'lesson',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _atMeta = const VerificationMeta('at');
  @override
  late final GeneratedColumn<DateTime> at = GeneratedColumn<DateTime>(
    'at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [lesson, at];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'finished_lessons';
  @override
  VerificationContext validateIntegrity(Insertable<FinishedLesson> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('lesson')) {
      context.handle(_lessonMeta, lesson.isAcceptableOrUnknown(data['lesson']!, _lessonMeta));
    } else if (isInserting) {
      context.missing(_lessonMeta);
    }
    if (data.containsKey('at')) {
      context.handle(_atMeta, at.isAcceptableOrUnknown(data['at']!, _atMeta));
    } else if (isInserting) {
      context.missing(_atMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {lesson};
  @override
  FinishedLesson map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FinishedLesson(
      lesson: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}lesson'])!,
      at: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}at'])!,
    );
  }

  @override
  $FinishedLessonsTable createAlias(String alias) {
    return $FinishedLessonsTable(attachedDatabase, alias);
  }
}

class FinishedLesson extends DataClass implements Insertable<FinishedLesson> {
  final String lesson;
  final DateTime at;
  const FinishedLesson({required this.lesson, required this.at});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['lesson'] = Variable<String>(lesson);
    map['at'] = Variable<DateTime>(at);
    return map;
  }

  FinishedLessonsCompanion toCompanion(bool nullToAbsent) {
    return FinishedLessonsCompanion(lesson: Value(lesson), at: Value(at));
  }

  factory FinishedLesson.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FinishedLesson(
      lesson: serializer.fromJson<String>(json['lesson']),
      at: serializer.fromJson<DateTime>(json['at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{'lesson': serializer.toJson<String>(lesson), 'at': serializer.toJson<DateTime>(at)};
  }

  FinishedLesson copyWith({String? lesson, DateTime? at}) =>
      FinishedLesson(lesson: lesson ?? this.lesson, at: at ?? this.at);
  FinishedLesson copyWithCompanion(FinishedLessonsCompanion data) {
    return FinishedLesson(
      lesson: data.lesson.present ? data.lesson.value : this.lesson,
      at: data.at.present ? data.at.value : this.at,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FinishedLesson(')
          ..write('lesson: $lesson, ')
          ..write('at: $at')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(lesson, at);
  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is FinishedLesson && other.lesson == this.lesson && other.at == this.at);
}

class FinishedLessonsCompanion extends UpdateCompanion<FinishedLesson> {
  final Value<String> lesson;
  final Value<DateTime> at;
  final Value<int> rowid;
  const FinishedLessonsCompanion({
    this.lesson = const Value.absent(),
    this.at = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FinishedLessonsCompanion.insert({required String lesson, required DateTime at, this.rowid = const Value.absent()})
    : lesson = Value(lesson),
      at = Value(at);
  static Insertable<FinishedLesson> custom({
    Expression<String>? lesson,
    Expression<DateTime>? at,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (lesson != null) 'lesson': lesson,
      if (at != null) 'at': at,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FinishedLessonsCompanion copyWith({Value<String>? lesson, Value<DateTime>? at, Value<int>? rowid}) {
    return FinishedLessonsCompanion(lesson: lesson ?? this.lesson, at: at ?? this.at, rowid: rowid ?? this.rowid);
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (lesson.present) {
      map['lesson'] = Variable<String>(lesson.value);
    }
    if (at.present) {
      map['at'] = Variable<DateTime>(at.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FinishedLessonsCompanion(')
          ..write('lesson: $lesson, ')
          ..write('at: $at, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PhraseCardsTable extends PhraseCards with TableInfo<$PhraseCardsTable, PhraseCard> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PhraseCardsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _phraseMeta = const VerificationMeta('phrase');
  @override
  late final GeneratedColumn<String> phrase = GeneratedColumn<String>(
    'phrase',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  @override
  late final GeneratedColumn<int> state = GeneratedColumn<int>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stepMeta = const VerificationMeta('step');
  @override
  late final GeneratedColumn<int> step = GeneratedColumn<int>(
    'step',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _stabilityMeta = const VerificationMeta('stability');
  @override
  late final GeneratedColumn<double> stability = GeneratedColumn<double>(
    'stability',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _difficultyMeta = const VerificationMeta('difficulty');
  @override
  late final GeneratedColumn<double> difficulty = GeneratedColumn<double>(
    'difficulty',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dueMeta = const VerificationMeta('due');
  @override
  late final GeneratedColumn<DateTime> due = GeneratedColumn<DateTime>(
    'due',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastReviewMeta = const VerificationMeta('lastReview');
  @override
  late final GeneratedColumn<DateTime> lastReview = GeneratedColumn<DateTime>(
    'last_review',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id, phrase, state, step, stability, difficulty, due, lastReview];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'phrase_cards';
  @override
  VerificationContext validateIntegrity(Insertable<PhraseCard> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('phrase')) {
      context.handle(_phraseMeta, phrase.isAcceptableOrUnknown(data['phrase']!, _phraseMeta));
    } else if (isInserting) {
      context.missing(_phraseMeta);
    }
    if (data.containsKey('state')) {
      context.handle(_stateMeta, state.isAcceptableOrUnknown(data['state']!, _stateMeta));
    } else if (isInserting) {
      context.missing(_stateMeta);
    }
    if (data.containsKey('step')) {
      context.handle(_stepMeta, step.isAcceptableOrUnknown(data['step']!, _stepMeta));
    }
    if (data.containsKey('stability')) {
      context.handle(_stabilityMeta, stability.isAcceptableOrUnknown(data['stability']!, _stabilityMeta));
    }
    if (data.containsKey('difficulty')) {
      context.handle(_difficultyMeta, difficulty.isAcceptableOrUnknown(data['difficulty']!, _difficultyMeta));
    }
    if (data.containsKey('due')) {
      context.handle(_dueMeta, due.isAcceptableOrUnknown(data['due']!, _dueMeta));
    } else if (isInserting) {
      context.missing(_dueMeta);
    }
    if (data.containsKey('last_review')) {
      context.handle(_lastReviewMeta, lastReview.isAcceptableOrUnknown(data['last_review']!, _lastReviewMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PhraseCard map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PhraseCard(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      phrase: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}phrase'])!,
      state: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}state'])!,
      step: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}step']),
      stability: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}stability']),
      difficulty: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}difficulty']),
      due: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}due'])!,
      lastReview: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}last_review']),
    );
  }

  @override
  $PhraseCardsTable createAlias(String alias) {
    return $PhraseCardsTable(attachedDatabase, alias);
  }
}

class PhraseCard extends DataClass implements Insertable<PhraseCard> {
  final int id;
  final String phrase;
  final int state;
  final int? step;
  final double? stability;
  final double? difficulty;
  final DateTime due;
  final DateTime? lastReview;
  const PhraseCard({
    required this.id,
    required this.phrase,
    required this.state,
    this.step,
    this.stability,
    this.difficulty,
    required this.due,
    this.lastReview,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['phrase'] = Variable<String>(phrase);
    map['state'] = Variable<int>(state);
    if (!nullToAbsent || step != null) {
      map['step'] = Variable<int>(step);
    }
    if (!nullToAbsent || stability != null) {
      map['stability'] = Variable<double>(stability);
    }
    if (!nullToAbsent || difficulty != null) {
      map['difficulty'] = Variable<double>(difficulty);
    }
    map['due'] = Variable<DateTime>(due);
    if (!nullToAbsent || lastReview != null) {
      map['last_review'] = Variable<DateTime>(lastReview);
    }
    return map;
  }

  PhraseCardsCompanion toCompanion(bool nullToAbsent) {
    return PhraseCardsCompanion(
      id: Value(id),
      phrase: Value(phrase),
      state: Value(state),
      step: step == null && nullToAbsent ? const Value.absent() : Value(step),
      stability: stability == null && nullToAbsent ? const Value.absent() : Value(stability),
      difficulty: difficulty == null && nullToAbsent ? const Value.absent() : Value(difficulty),
      due: Value(due),
      lastReview: lastReview == null && nullToAbsent ? const Value.absent() : Value(lastReview),
    );
  }

  factory PhraseCard.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PhraseCard(
      id: serializer.fromJson<int>(json['id']),
      phrase: serializer.fromJson<String>(json['phrase']),
      state: serializer.fromJson<int>(json['state']),
      step: serializer.fromJson<int?>(json['step']),
      stability: serializer.fromJson<double?>(json['stability']),
      difficulty: serializer.fromJson<double?>(json['difficulty']),
      due: serializer.fromJson<DateTime>(json['due']),
      lastReview: serializer.fromJson<DateTime?>(json['lastReview']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'phrase': serializer.toJson<String>(phrase),
      'state': serializer.toJson<int>(state),
      'step': serializer.toJson<int?>(step),
      'stability': serializer.toJson<double?>(stability),
      'difficulty': serializer.toJson<double?>(difficulty),
      'due': serializer.toJson<DateTime>(due),
      'lastReview': serializer.toJson<DateTime?>(lastReview),
    };
  }

  PhraseCard copyWith({
    int? id,
    String? phrase,
    int? state,
    Value<int?> step = const Value.absent(),
    Value<double?> stability = const Value.absent(),
    Value<double?> difficulty = const Value.absent(),
    DateTime? due,
    Value<DateTime?> lastReview = const Value.absent(),
  }) => PhraseCard(
    id: id ?? this.id,
    phrase: phrase ?? this.phrase,
    state: state ?? this.state,
    step: step.present ? step.value : this.step,
    stability: stability.present ? stability.value : this.stability,
    difficulty: difficulty.present ? difficulty.value : this.difficulty,
    due: due ?? this.due,
    lastReview: lastReview.present ? lastReview.value : this.lastReview,
  );
  PhraseCard copyWithCompanion(PhraseCardsCompanion data) {
    return PhraseCard(
      id: data.id.present ? data.id.value : this.id,
      phrase: data.phrase.present ? data.phrase.value : this.phrase,
      state: data.state.present ? data.state.value : this.state,
      step: data.step.present ? data.step.value : this.step,
      stability: data.stability.present ? data.stability.value : this.stability,
      difficulty: data.difficulty.present ? data.difficulty.value : this.difficulty,
      due: data.due.present ? data.due.value : this.due,
      lastReview: data.lastReview.present ? data.lastReview.value : this.lastReview,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PhraseCard(')
          ..write('id: $id, ')
          ..write('phrase: $phrase, ')
          ..write('state: $state, ')
          ..write('step: $step, ')
          ..write('stability: $stability, ')
          ..write('difficulty: $difficulty, ')
          ..write('due: $due, ')
          ..write('lastReview: $lastReview')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, phrase, state, step, stability, difficulty, due, lastReview);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PhraseCard &&
          other.id == this.id &&
          other.phrase == this.phrase &&
          other.state == this.state &&
          other.step == this.step &&
          other.stability == this.stability &&
          other.difficulty == this.difficulty &&
          other.due == this.due &&
          other.lastReview == this.lastReview);
}

class PhraseCardsCompanion extends UpdateCompanion<PhraseCard> {
  final Value<int> id;
  final Value<String> phrase;
  final Value<int> state;
  final Value<int?> step;
  final Value<double?> stability;
  final Value<double?> difficulty;
  final Value<DateTime> due;
  final Value<DateTime?> lastReview;
  const PhraseCardsCompanion({
    this.id = const Value.absent(),
    this.phrase = const Value.absent(),
    this.state = const Value.absent(),
    this.step = const Value.absent(),
    this.stability = const Value.absent(),
    this.difficulty = const Value.absent(),
    this.due = const Value.absent(),
    this.lastReview = const Value.absent(),
  });
  PhraseCardsCompanion.insert({
    this.id = const Value.absent(),
    required String phrase,
    required int state,
    this.step = const Value.absent(),
    this.stability = const Value.absent(),
    this.difficulty = const Value.absent(),
    required DateTime due,
    this.lastReview = const Value.absent(),
  }) : phrase = Value(phrase),
       state = Value(state),
       due = Value(due);
  static Insertable<PhraseCard> custom({
    Expression<int>? id,
    Expression<String>? phrase,
    Expression<int>? state,
    Expression<int>? step,
    Expression<double>? stability,
    Expression<double>? difficulty,
    Expression<DateTime>? due,
    Expression<DateTime>? lastReview,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (phrase != null) 'phrase': phrase,
      if (state != null) 'state': state,
      if (step != null) 'step': step,
      if (stability != null) 'stability': stability,
      if (difficulty != null) 'difficulty': difficulty,
      if (due != null) 'due': due,
      if (lastReview != null) 'last_review': lastReview,
    });
  }

  PhraseCardsCompanion copyWith({
    Value<int>? id,
    Value<String>? phrase,
    Value<int>? state,
    Value<int?>? step,
    Value<double?>? stability,
    Value<double?>? difficulty,
    Value<DateTime>? due,
    Value<DateTime?>? lastReview,
  }) {
    return PhraseCardsCompanion(
      id: id ?? this.id,
      phrase: phrase ?? this.phrase,
      state: state ?? this.state,
      step: step ?? this.step,
      stability: stability ?? this.stability,
      difficulty: difficulty ?? this.difficulty,
      due: due ?? this.due,
      lastReview: lastReview ?? this.lastReview,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (phrase.present) {
      map['phrase'] = Variable<String>(phrase.value);
    }
    if (state.present) {
      map['state'] = Variable<int>(state.value);
    }
    if (step.present) {
      map['step'] = Variable<int>(step.value);
    }
    if (stability.present) {
      map['stability'] = Variable<double>(stability.value);
    }
    if (difficulty.present) {
      map['difficulty'] = Variable<double>(difficulty.value);
    }
    if (due.present) {
      map['due'] = Variable<DateTime>(due.value);
    }
    if (lastReview.present) {
      map['last_review'] = Variable<DateTime>(lastReview.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PhraseCardsCompanion(')
          ..write('id: $id, ')
          ..write('phrase: $phrase, ')
          ..write('state: $state, ')
          ..write('step: $step, ')
          ..write('stability: $stability, ')
          ..write('difficulty: $difficulty, ')
          ..write('due: $due, ')
          ..write('lastReview: $lastReview')
          ..write(')'))
        .toString();
  }
}

class $ReviewsTable extends Reviews with TableInfo<$ReviewsTable, Review> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReviewsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _phraseMeta = const VerificationMeta('phrase');
  @override
  late final GeneratedColumn<String> phrase = GeneratedColumn<String>(
    'phrase',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ratingMeta = const VerificationMeta('rating');
  @override
  late final GeneratedColumn<int> rating = GeneratedColumn<int>(
    'rating',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _atMeta = const VerificationMeta('at');
  @override
  late final GeneratedColumn<DateTime> at = GeneratedColumn<DateTime>(
    'at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dayMeta = const VerificationMeta('day');
  @override
  late final GeneratedColumn<int> day = GeneratedColumn<int>(
    'day',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, phrase, rating, at, day];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reviews';
  @override
  VerificationContext validateIntegrity(Insertable<Review> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('phrase')) {
      context.handle(_phraseMeta, phrase.isAcceptableOrUnknown(data['phrase']!, _phraseMeta));
    } else if (isInserting) {
      context.missing(_phraseMeta);
    }
    if (data.containsKey('rating')) {
      context.handle(_ratingMeta, rating.isAcceptableOrUnknown(data['rating']!, _ratingMeta));
    } else if (isInserting) {
      context.missing(_ratingMeta);
    }
    if (data.containsKey('at')) {
      context.handle(_atMeta, at.isAcceptableOrUnknown(data['at']!, _atMeta));
    } else if (isInserting) {
      context.missing(_atMeta);
    }
    if (data.containsKey('day')) {
      context.handle(_dayMeta, day.isAcceptableOrUnknown(data['day']!, _dayMeta));
    } else if (isInserting) {
      context.missing(_dayMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Review map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Review(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      phrase: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}phrase'])!,
      rating: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}rating'])!,
      at: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}at'])!,
      day: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}day'])!,
    );
  }

  @override
  $ReviewsTable createAlias(String alias) {
    return $ReviewsTable(attachedDatabase, alias);
  }
}

class Review extends DataClass implements Insertable<Review> {
  final int id;
  final String phrase;

  /// FSRS's rating value: 1 again, 2 hard, 3 good, 4 easy.
  final int rating;
  final DateTime at;

  /// The local calendar day it happened on, as days since 1970-01-01.
  final int day;
  const Review({required this.id, required this.phrase, required this.rating, required this.at, required this.day});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['phrase'] = Variable<String>(phrase);
    map['rating'] = Variable<int>(rating);
    map['at'] = Variable<DateTime>(at);
    map['day'] = Variable<int>(day);
    return map;
  }

  ReviewsCompanion toCompanion(bool nullToAbsent) {
    return ReviewsCompanion(
      id: Value(id),
      phrase: Value(phrase),
      rating: Value(rating),
      at: Value(at),
      day: Value(day),
    );
  }

  factory Review.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Review(
      id: serializer.fromJson<int>(json['id']),
      phrase: serializer.fromJson<String>(json['phrase']),
      rating: serializer.fromJson<int>(json['rating']),
      at: serializer.fromJson<DateTime>(json['at']),
      day: serializer.fromJson<int>(json['day']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'phrase': serializer.toJson<String>(phrase),
      'rating': serializer.toJson<int>(rating),
      'at': serializer.toJson<DateTime>(at),
      'day': serializer.toJson<int>(day),
    };
  }

  Review copyWith({int? id, String? phrase, int? rating, DateTime? at, int? day}) => Review(
    id: id ?? this.id,
    phrase: phrase ?? this.phrase,
    rating: rating ?? this.rating,
    at: at ?? this.at,
    day: day ?? this.day,
  );
  Review copyWithCompanion(ReviewsCompanion data) {
    return Review(
      id: data.id.present ? data.id.value : this.id,
      phrase: data.phrase.present ? data.phrase.value : this.phrase,
      rating: data.rating.present ? data.rating.value : this.rating,
      at: data.at.present ? data.at.value : this.at,
      day: data.day.present ? data.day.value : this.day,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Review(')
          ..write('id: $id, ')
          ..write('phrase: $phrase, ')
          ..write('rating: $rating, ')
          ..write('at: $at, ')
          ..write('day: $day')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, phrase, rating, at, day);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Review &&
          other.id == this.id &&
          other.phrase == this.phrase &&
          other.rating == this.rating &&
          other.at == this.at &&
          other.day == this.day);
}

class ReviewsCompanion extends UpdateCompanion<Review> {
  final Value<int> id;
  final Value<String> phrase;
  final Value<int> rating;
  final Value<DateTime> at;
  final Value<int> day;
  const ReviewsCompanion({
    this.id = const Value.absent(),
    this.phrase = const Value.absent(),
    this.rating = const Value.absent(),
    this.at = const Value.absent(),
    this.day = const Value.absent(),
  });
  ReviewsCompanion.insert({
    this.id = const Value.absent(),
    required String phrase,
    required int rating,
    required DateTime at,
    required int day,
  }) : phrase = Value(phrase),
       rating = Value(rating),
       at = Value(at),
       day = Value(day);
  static Insertable<Review> custom({
    Expression<int>? id,
    Expression<String>? phrase,
    Expression<int>? rating,
    Expression<DateTime>? at,
    Expression<int>? day,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (phrase != null) 'phrase': phrase,
      if (rating != null) 'rating': rating,
      if (at != null) 'at': at,
      if (day != null) 'day': day,
    });
  }

  ReviewsCompanion copyWith({
    Value<int>? id,
    Value<String>? phrase,
    Value<int>? rating,
    Value<DateTime>? at,
    Value<int>? day,
  }) {
    return ReviewsCompanion(
      id: id ?? this.id,
      phrase: phrase ?? this.phrase,
      rating: rating ?? this.rating,
      at: at ?? this.at,
      day: day ?? this.day,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (phrase.present) {
      map['phrase'] = Variable<String>(phrase.value);
    }
    if (rating.present) {
      map['rating'] = Variable<int>(rating.value);
    }
    if (at.present) {
      map['at'] = Variable<DateTime>(at.value);
    }
    if (day.present) {
      map['day'] = Variable<int>(day.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReviewsCompanion(')
          ..write('id: $id, ')
          ..write('phrase: $phrase, ')
          ..write('rating: $rating, ')
          ..write('at: $at, ')
          ..write('day: $day')
          ..write(')'))
        .toString();
  }
}

class $SessionsTable extends Sessions with TableInfo<$SessionsTable, Session> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SessionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _atMeta = const VerificationMeta('at');
  @override
  late final GeneratedColumn<DateTime> at = GeneratedColumn<DateTime>(
    'at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dayMeta = const VerificationMeta('day');
  @override
  late final GeneratedColumn<int> day = GeneratedColumn<int>(
    'day',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, at, day];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sessions';
  @override
  VerificationContext validateIntegrity(Insertable<Session> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('at')) {
      context.handle(_atMeta, at.isAcceptableOrUnknown(data['at']!, _atMeta));
    } else if (isInserting) {
      context.missing(_atMeta);
    }
    if (data.containsKey('day')) {
      context.handle(_dayMeta, day.isAcceptableOrUnknown(data['day']!, _dayMeta));
    } else if (isInserting) {
      context.missing(_dayMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Session map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Session(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      at: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}at'])!,
      day: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}day'])!,
    );
  }

  @override
  $SessionsTable createAlias(String alias) {
    return $SessionsTable(attachedDatabase, alias);
  }
}

class Session extends DataClass implements Insertable<Session> {
  final int id;
  final DateTime at;

  /// As [Reviews.day].
  final int day;
  const Session({required this.id, required this.at, required this.day});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['at'] = Variable<DateTime>(at);
    map['day'] = Variable<int>(day);
    return map;
  }

  SessionsCompanion toCompanion(bool nullToAbsent) {
    return SessionsCompanion(id: Value(id), at: Value(at), day: Value(day));
  }

  factory Session.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Session(
      id: serializer.fromJson<int>(json['id']),
      at: serializer.fromJson<DateTime>(json['at']),
      day: serializer.fromJson<int>(json['day']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'at': serializer.toJson<DateTime>(at),
      'day': serializer.toJson<int>(day),
    };
  }

  Session copyWith({int? id, DateTime? at, int? day}) =>
      Session(id: id ?? this.id, at: at ?? this.at, day: day ?? this.day);
  Session copyWithCompanion(SessionsCompanion data) {
    return Session(
      id: data.id.present ? data.id.value : this.id,
      at: data.at.present ? data.at.value : this.at,
      day: data.day.present ? data.day.value : this.day,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Session(')
          ..write('id: $id, ')
          ..write('at: $at, ')
          ..write('day: $day')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, at, day);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Session && other.id == this.id && other.at == this.at && other.day == this.day);
}

class SessionsCompanion extends UpdateCompanion<Session> {
  final Value<int> id;
  final Value<DateTime> at;
  final Value<int> day;
  const SessionsCompanion({
    this.id = const Value.absent(),
    this.at = const Value.absent(),
    this.day = const Value.absent(),
  });
  SessionsCompanion.insert({this.id = const Value.absent(), required DateTime at, required int day})
    : at = Value(at),
      day = Value(day);
  static Insertable<Session> custom({Expression<int>? id, Expression<DateTime>? at, Expression<int>? day}) {
    return RawValuesInsertable({if (id != null) 'id': id, if (at != null) 'at': at, if (day != null) 'day': day});
  }

  SessionsCompanion copyWith({Value<int>? id, Value<DateTime>? at, Value<int>? day}) {
    return SessionsCompanion(id: id ?? this.id, at: at ?? this.at, day: day ?? this.day);
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (at.present) {
      map['at'] = Variable<DateTime>(at.value);
    }
    if (day.present) {
      map['day'] = Variable<int>(day.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SessionsCompanion(')
          ..write('id: $id, ')
          ..write('at: $at, ')
          ..write('day: $day')
          ..write(')'))
        .toString();
  }
}

abstract class _$ProgressDatabase extends GeneratedDatabase {
  _$ProgressDatabase(QueryExecutor e) : super(e);
  $ProgressDatabaseManager get managers => $ProgressDatabaseManager(this);
  late final $FinishedLessonsTable finishedLessons = $FinishedLessonsTable(this);
  late final $PhraseCardsTable phraseCards = $PhraseCardsTable(this);
  late final $ReviewsTable reviews = $ReviewsTable(this);
  late final $SessionsTable sessions = $SessionsTable(this);
  late final Index phraseCardsDue = Index('phrase_cards_due', 'CREATE INDEX phrase_cards_due ON phrase_cards (due)');
  late final Index reviewsDay = Index('reviews_day', 'CREATE INDEX reviews_day ON reviews (day)');
  late final Index sessionsDay = Index('sessions_day', 'CREATE INDEX sessions_day ON sessions (day)');
  @override
  Iterable<TableInfo<Table, Object?>> get allTables => allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    finishedLessons,
    phraseCards,
    reviews,
    sessions,
    phraseCardsDue,
    reviewsDay,
    sessionsDay,
  ];
}

typedef $$FinishedLessonsTableCreateCompanionBuilder =
    FinishedLessonsCompanion Function({required String lesson, required DateTime at, Value<int> rowid});
typedef $$FinishedLessonsTableUpdateCompanionBuilder =
    FinishedLessonsCompanion Function({Value<String> lesson, Value<DateTime> at, Value<int> rowid});

class $$FinishedLessonsTableFilterComposer extends Composer<_$ProgressDatabase, $FinishedLessonsTable> {
  $$FinishedLessonsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get lesson =>
      $composableBuilder(column: $table.lesson, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get at => $composableBuilder(column: $table.at, builder: (column) => ColumnFilters(column));
}

class $$FinishedLessonsTableOrderingComposer extends Composer<_$ProgressDatabase, $FinishedLessonsTable> {
  $$FinishedLessonsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get lesson =>
      $composableBuilder(column: $table.lesson, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get at =>
      $composableBuilder(column: $table.at, builder: (column) => ColumnOrderings(column));
}

class $$FinishedLessonsTableAnnotationComposer extends Composer<_$ProgressDatabase, $FinishedLessonsTable> {
  $$FinishedLessonsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get lesson => $composableBuilder(column: $table.lesson, builder: (column) => column);

  GeneratedColumn<DateTime> get at => $composableBuilder(column: $table.at, builder: (column) => column);
}

class $$FinishedLessonsTableTableManager
    extends
        RootTableManager<
          _$ProgressDatabase,
          $FinishedLessonsTable,
          FinishedLesson,
          $$FinishedLessonsTableFilterComposer,
          $$FinishedLessonsTableOrderingComposer,
          $$FinishedLessonsTableAnnotationComposer,
          $$FinishedLessonsTableCreateCompanionBuilder,
          $$FinishedLessonsTableUpdateCompanionBuilder,
          (FinishedLesson, BaseReferences<_$ProgressDatabase, $FinishedLessonsTable, FinishedLesson>),
          FinishedLesson,
          PrefetchHooks Function()
        > {
  $$FinishedLessonsTableTableManager(_$ProgressDatabase db, $FinishedLessonsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$FinishedLessonsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$FinishedLessonsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$FinishedLessonsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> lesson = const Value.absent(),
                Value<DateTime> at = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FinishedLessonsCompanion(lesson: lesson, at: at, rowid: rowid),
          createCompanionCallback:
              ({required String lesson, required DateTime at, Value<int> rowid = const Value.absent()}) =>
                  FinishedLessonsCompanion.insert(lesson: lesson, at: at, rowid: rowid),
          withReferenceMapper: (p0) => p0.map((e) => (e.readTable(table), BaseReferences(db, table, e))).toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$FinishedLessonsTableProcessedTableManager =
    ProcessedTableManager<
      _$ProgressDatabase,
      $FinishedLessonsTable,
      FinishedLesson,
      $$FinishedLessonsTableFilterComposer,
      $$FinishedLessonsTableOrderingComposer,
      $$FinishedLessonsTableAnnotationComposer,
      $$FinishedLessonsTableCreateCompanionBuilder,
      $$FinishedLessonsTableUpdateCompanionBuilder,
      (FinishedLesson, BaseReferences<_$ProgressDatabase, $FinishedLessonsTable, FinishedLesson>),
      FinishedLesson,
      PrefetchHooks Function()
    >;
typedef $$PhraseCardsTableCreateCompanionBuilder =
    PhraseCardsCompanion Function({
      Value<int> id,
      required String phrase,
      required int state,
      Value<int?> step,
      Value<double?> stability,
      Value<double?> difficulty,
      required DateTime due,
      Value<DateTime?> lastReview,
    });
typedef $$PhraseCardsTableUpdateCompanionBuilder =
    PhraseCardsCompanion Function({
      Value<int> id,
      Value<String> phrase,
      Value<int> state,
      Value<int?> step,
      Value<double?> stability,
      Value<double?> difficulty,
      Value<DateTime> due,
      Value<DateTime?> lastReview,
    });

class $$PhraseCardsTableFilterComposer extends Composer<_$ProgressDatabase, $PhraseCardsTable> {
  $$PhraseCardsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get phrase =>
      $composableBuilder(column: $table.phrase, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get state => $composableBuilder(column: $table.state, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get step => $composableBuilder(column: $table.step, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get stability =>
      $composableBuilder(column: $table.stability, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get difficulty =>
      $composableBuilder(column: $table.difficulty, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get due => $composableBuilder(column: $table.due, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get lastReview =>
      $composableBuilder(column: $table.lastReview, builder: (column) => ColumnFilters(column));
}

class $$PhraseCardsTableOrderingComposer extends Composer<_$ProgressDatabase, $PhraseCardsTable> {
  $$PhraseCardsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get phrase =>
      $composableBuilder(column: $table.phrase, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get state =>
      $composableBuilder(column: $table.state, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get step =>
      $composableBuilder(column: $table.step, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get stability =>
      $composableBuilder(column: $table.stability, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get difficulty =>
      $composableBuilder(column: $table.difficulty, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get due =>
      $composableBuilder(column: $table.due, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get lastReview =>
      $composableBuilder(column: $table.lastReview, builder: (column) => ColumnOrderings(column));
}

class $$PhraseCardsTableAnnotationComposer extends Composer<_$ProgressDatabase, $PhraseCardsTable> {
  $$PhraseCardsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get phrase => $composableBuilder(column: $table.phrase, builder: (column) => column);

  GeneratedColumn<int> get state => $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<int> get step => $composableBuilder(column: $table.step, builder: (column) => column);

  GeneratedColumn<double> get stability => $composableBuilder(column: $table.stability, builder: (column) => column);

  GeneratedColumn<double> get difficulty => $composableBuilder(column: $table.difficulty, builder: (column) => column);

  GeneratedColumn<DateTime> get due => $composableBuilder(column: $table.due, builder: (column) => column);

  GeneratedColumn<DateTime> get lastReview =>
      $composableBuilder(column: $table.lastReview, builder: (column) => column);
}

class $$PhraseCardsTableTableManager
    extends
        RootTableManager<
          _$ProgressDatabase,
          $PhraseCardsTable,
          PhraseCard,
          $$PhraseCardsTableFilterComposer,
          $$PhraseCardsTableOrderingComposer,
          $$PhraseCardsTableAnnotationComposer,
          $$PhraseCardsTableCreateCompanionBuilder,
          $$PhraseCardsTableUpdateCompanionBuilder,
          (PhraseCard, BaseReferences<_$ProgressDatabase, $PhraseCardsTable, PhraseCard>),
          PhraseCard,
          PrefetchHooks Function()
        > {
  $$PhraseCardsTableTableManager(_$ProgressDatabase db, $PhraseCardsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$PhraseCardsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$PhraseCardsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$PhraseCardsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> phrase = const Value.absent(),
                Value<int> state = const Value.absent(),
                Value<int?> step = const Value.absent(),
                Value<double?> stability = const Value.absent(),
                Value<double?> difficulty = const Value.absent(),
                Value<DateTime> due = const Value.absent(),
                Value<DateTime?> lastReview = const Value.absent(),
              }) => PhraseCardsCompanion(
                id: id,
                phrase: phrase,
                state: state,
                step: step,
                stability: stability,
                difficulty: difficulty,
                due: due,
                lastReview: lastReview,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String phrase,
                required int state,
                Value<int?> step = const Value.absent(),
                Value<double?> stability = const Value.absent(),
                Value<double?> difficulty = const Value.absent(),
                required DateTime due,
                Value<DateTime?> lastReview = const Value.absent(),
              }) => PhraseCardsCompanion.insert(
                id: id,
                phrase: phrase,
                state: state,
                step: step,
                stability: stability,
                difficulty: difficulty,
                due: due,
                lastReview: lastReview,
              ),
          withReferenceMapper: (p0) => p0.map((e) => (e.readTable(table), BaseReferences(db, table, e))).toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PhraseCardsTableProcessedTableManager =
    ProcessedTableManager<
      _$ProgressDatabase,
      $PhraseCardsTable,
      PhraseCard,
      $$PhraseCardsTableFilterComposer,
      $$PhraseCardsTableOrderingComposer,
      $$PhraseCardsTableAnnotationComposer,
      $$PhraseCardsTableCreateCompanionBuilder,
      $$PhraseCardsTableUpdateCompanionBuilder,
      (PhraseCard, BaseReferences<_$ProgressDatabase, $PhraseCardsTable, PhraseCard>),
      PhraseCard,
      PrefetchHooks Function()
    >;
typedef $$ReviewsTableCreateCompanionBuilder =
    ReviewsCompanion Function({
      Value<int> id,
      required String phrase,
      required int rating,
      required DateTime at,
      required int day,
    });
typedef $$ReviewsTableUpdateCompanionBuilder =
    ReviewsCompanion Function({
      Value<int> id,
      Value<String> phrase,
      Value<int> rating,
      Value<DateTime> at,
      Value<int> day,
    });

class $$ReviewsTableFilterComposer extends Composer<_$ProgressDatabase, $ReviewsTable> {
  $$ReviewsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get phrase =>
      $composableBuilder(column: $table.phrase, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get rating =>
      $composableBuilder(column: $table.rating, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get at => $composableBuilder(column: $table.at, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get day => $composableBuilder(column: $table.day, builder: (column) => ColumnFilters(column));
}

class $$ReviewsTableOrderingComposer extends Composer<_$ProgressDatabase, $ReviewsTable> {
  $$ReviewsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get phrase =>
      $composableBuilder(column: $table.phrase, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get rating =>
      $composableBuilder(column: $table.rating, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get at =>
      $composableBuilder(column: $table.at, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get day => $composableBuilder(column: $table.day, builder: (column) => ColumnOrderings(column));
}

class $$ReviewsTableAnnotationComposer extends Composer<_$ProgressDatabase, $ReviewsTable> {
  $$ReviewsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get phrase => $composableBuilder(column: $table.phrase, builder: (column) => column);

  GeneratedColumn<int> get rating => $composableBuilder(column: $table.rating, builder: (column) => column);

  GeneratedColumn<DateTime> get at => $composableBuilder(column: $table.at, builder: (column) => column);

  GeneratedColumn<int> get day => $composableBuilder(column: $table.day, builder: (column) => column);
}

class $$ReviewsTableTableManager
    extends
        RootTableManager<
          _$ProgressDatabase,
          $ReviewsTable,
          Review,
          $$ReviewsTableFilterComposer,
          $$ReviewsTableOrderingComposer,
          $$ReviewsTableAnnotationComposer,
          $$ReviewsTableCreateCompanionBuilder,
          $$ReviewsTableUpdateCompanionBuilder,
          (Review, BaseReferences<_$ProgressDatabase, $ReviewsTable, Review>),
          Review,
          PrefetchHooks Function()
        > {
  $$ReviewsTableTableManager(_$ProgressDatabase db, $ReviewsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$ReviewsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$ReviewsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$ReviewsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> phrase = const Value.absent(),
                Value<int> rating = const Value.absent(),
                Value<DateTime> at = const Value.absent(),
                Value<int> day = const Value.absent(),
              }) => ReviewsCompanion(id: id, phrase: phrase, rating: rating, at: at, day: day),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String phrase,
                required int rating,
                required DateTime at,
                required int day,
              }) => ReviewsCompanion.insert(id: id, phrase: phrase, rating: rating, at: at, day: day),
          withReferenceMapper: (p0) => p0.map((e) => (e.readTable(table), BaseReferences(db, table, e))).toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ReviewsTableProcessedTableManager =
    ProcessedTableManager<
      _$ProgressDatabase,
      $ReviewsTable,
      Review,
      $$ReviewsTableFilterComposer,
      $$ReviewsTableOrderingComposer,
      $$ReviewsTableAnnotationComposer,
      $$ReviewsTableCreateCompanionBuilder,
      $$ReviewsTableUpdateCompanionBuilder,
      (Review, BaseReferences<_$ProgressDatabase, $ReviewsTable, Review>),
      Review,
      PrefetchHooks Function()
    >;
typedef $$SessionsTableCreateCompanionBuilder =
    SessionsCompanion Function({Value<int> id, required DateTime at, required int day});
typedef $$SessionsTableUpdateCompanionBuilder =
    SessionsCompanion Function({Value<int> id, Value<DateTime> at, Value<int> day});

class $$SessionsTableFilterComposer extends Composer<_$ProgressDatabase, $SessionsTable> {
  $$SessionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get at => $composableBuilder(column: $table.at, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get day => $composableBuilder(column: $table.day, builder: (column) => ColumnFilters(column));
}

class $$SessionsTableOrderingComposer extends Composer<_$ProgressDatabase, $SessionsTable> {
  $$SessionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get at =>
      $composableBuilder(column: $table.at, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get day => $composableBuilder(column: $table.day, builder: (column) => ColumnOrderings(column));
}

class $$SessionsTableAnnotationComposer extends Composer<_$ProgressDatabase, $SessionsTable> {
  $$SessionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get at => $composableBuilder(column: $table.at, builder: (column) => column);

  GeneratedColumn<int> get day => $composableBuilder(column: $table.day, builder: (column) => column);
}

class $$SessionsTableTableManager
    extends
        RootTableManager<
          _$ProgressDatabase,
          $SessionsTable,
          Session,
          $$SessionsTableFilterComposer,
          $$SessionsTableOrderingComposer,
          $$SessionsTableAnnotationComposer,
          $$SessionsTableCreateCompanionBuilder,
          $$SessionsTableUpdateCompanionBuilder,
          (Session, BaseReferences<_$ProgressDatabase, $SessionsTable, Session>),
          Session,
          PrefetchHooks Function()
        > {
  $$SessionsTableTableManager(_$ProgressDatabase db, $SessionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SessionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$SessionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$SessionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<DateTime> at = const Value.absent(),
                Value<int> day = const Value.absent(),
              }) => SessionsCompanion(id: id, at: at, day: day),
          createCompanionCallback: ({Value<int> id = const Value.absent(), required DateTime at, required int day}) =>
              SessionsCompanion.insert(id: id, at: at, day: day),
          withReferenceMapper: (p0) => p0.map((e) => (e.readTable(table), BaseReferences(db, table, e))).toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SessionsTableProcessedTableManager =
    ProcessedTableManager<
      _$ProgressDatabase,
      $SessionsTable,
      Session,
      $$SessionsTableFilterComposer,
      $$SessionsTableOrderingComposer,
      $$SessionsTableAnnotationComposer,
      $$SessionsTableCreateCompanionBuilder,
      $$SessionsTableUpdateCompanionBuilder,
      (Session, BaseReferences<_$ProgressDatabase, $SessionsTable, Session>),
      Session,
      PrefetchHooks Function()
    >;

class $ProgressDatabaseManager {
  final _$ProgressDatabase _db;
  $ProgressDatabaseManager(this._db);
  $$FinishedLessonsTableTableManager get finishedLessons =>
      $$FinishedLessonsTableTableManager(_db, _db.finishedLessons);
  $$PhraseCardsTableTableManager get phraseCards => $$PhraseCardsTableTableManager(_db, _db.phraseCards);
  $$ReviewsTableTableManager get reviews => $$ReviewsTableTableManager(_db, _db.reviews);
  $$SessionsTableTableManager get sessions => $$SessionsTableTableManager(_db, _db.sessions);
}
