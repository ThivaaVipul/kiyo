import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:flutter/services.dart';

typedef Json = Map<String, Object?>;

/// Text in both teaching languages.
class LocalText extends Equatable {
  const LocalText({required this.ta, required this.en});

  factory LocalText.fromJson(Object? json) {
    final map = json! as Json;
    return LocalText(ta: map['ta']! as String, en: map['en']! as String);
  }

  final String ta;
  final String en;

  /// The text for a language code: English for `en`, Tamil otherwise.
  String of(String language) => language == 'en' ? en : ta;

  @override
  List<Object?> get props => [ta, en];
}

/// A voice clip as packed by tools/kiyo_tools/pack.py.
class Clip extends Equatable {
  const Clip({required this.file, required this.ms, required this.mouth});

  factory Clip.fromJson(Object? json) {
    final map = json! as Json;
    return Clip(file: map['file']! as String, ms: map['ms']! as int, mouth: map['mouth']! as String);
  }

  /// Relative to the app's assets folder, for example `audio/f2/hello.ayubowan.ogg`.
  final String file;
  final int ms;

  /// The mouth track: one digit per frame at 30 fps.
  final String mouth;

  String get asset => 'assets/$file';

  @override
  List<Object?> get props => [file, ms, mouth];
}

class Phrase extends Equatable {
  const Phrase({
    required this.id,
    required this.si,
    required this.meaning,
    required this.lettersTa,
    required this.lettersEn,
    required this.clips,
    this.tip,
  });

  factory Phrase.fromJson(Object? json) {
    final map = json! as Json;
    final letters = map['letters']! as Json;
    final clips = map['clips'] as Json? ?? const {};
    return Phrase(
      id: map['id']! as String,
      si: map['si']! as String,
      meaning: LocalText(ta: map['ta']! as String, en: map['en']! as String),
      lettersTa: letters['ta']! as String,
      lettersEn: letters['en']! as String,
      clips: {for (final entry in clips.entries) entry.key: Clip.fromJson(entry.value)},
      tip: map['tip'] == null ? null : LocalText.fromJson(map['tip']),
    );
  }

  final String id;

  /// Spoken Sinhala.
  final String si;
  final LocalText meaning;

  /// The same words in Tamil letters (with the small voiced and "ae" marks) and in English letters.
  final String lettersTa;
  final String lettersEn;

  /// One clip per voice that says this phrase.
  final Map<String, Clip> clips;
  final LocalText? tip;

  String get lessonId => id.substring(0, id.indexOf('.'));

  @override
  List<Object?> get props => [id, si, meaning, lettersTa, lettersEn, clips, tip];
}

class Line extends Equatable {
  const Line({required this.speaker, required this.phrase});

  factory Line.fromJson(Object? json) {
    final map = json! as Json;
    return Line(speaker: map['speaker']! as String, phrase: map['phrase']! as String);
  }

  final String speaker;
  final String phrase;

  @override
  List<Object?> get props => [speaker, phrase];
}

class CastMember extends Equatable {
  const CastMember({required this.id, required this.name, required this.voice});

  final String id;
  final LocalText name;
  final String voice;

  @override
  List<Object?> get props => [id, name, voice];
}

class Lesson extends Equatable {
  const Lesson({
    required this.id,
    required this.unit,
    required this.order,
    required this.title,
    required this.scene,
    required this.narrator,
    required this.cast,
    required this.dialogue,
    required this.phrases,
  });

  factory Lesson.fromJson(Object? json) {
    final map = json! as Json;
    final cast = map['cast']! as Json;
    return Lesson(
      id: map['id']! as String,
      unit: map['unit']! as String,
      order: map['order']! as int,
      title: LocalText.fromJson(map['title']),
      scene: map['scene']! as String,
      narrator: map['narrator']! as String,
      cast: {
        for (final entry in cast.entries)
          entry.key: CastMember(
            id: entry.key,
            name: LocalText.fromJson((entry.value! as Json)['name']),
            voice: (entry.value! as Json)['voice']! as String,
          ),
      },
      dialogue: [for (final line in map['dialogue']! as List<Object?>) Line.fromJson(line)],
      phrases: [for (final phrase in map['phrases']! as List<Object?>) Phrase.fromJson(phrase)],
    );
  }

  final String id;
  final String unit;
  final int order;
  final LocalText title;

  /// The scene kit id (lib/art/scene.dart).
  final String scene;

  /// Who reads the phrase cards.
  final String narrator;
  final Map<String, CastMember> cast;
  final List<Line> dialogue;

  /// The phrases this lesson teaches, in teaching order. Dialogue lines may use earlier lessons' phrases.
  final List<Phrase> phrases;

  @override
  List<Object?> get props => [id, unit, order, title, scene, narrator, cast, dialogue, phrases];
}

class LessonEntry extends Equatable {
  const LessonEntry({
    required this.id,
    required this.unit,
    required this.order,
    required this.title,
    required this.phraseCount,
  });

  factory LessonEntry.fromJson(Object? json) {
    final map = json! as Json;
    return LessonEntry(
      id: map['id']! as String,
      unit: map['unit']! as String,
      order: map['order']! as int,
      title: LocalText.fromJson(map['title']),
      phraseCount: map['phrases']! as int,
    );
  }

  final String id;
  final String unit;
  final int order;
  final LocalText title;
  final int phraseCount;

  @override
  List<Object?> get props => [id, unit, order, title, phraseCount];
}

/// A stop on the course path: a lesson or a letter set of the Letters course.
enum PathKind { lesson, letters }

class PathItem extends Equatable {
  const PathItem(this.kind, this.id);

  factory PathItem.fromJson(Object? json) {
    final map = json! as Json;
    return PathItem(PathKind.values.byName(map['kind']! as String), map['id']! as String);
  }

  final PathKind kind;
  final String id;

  @override
  List<Object?> get props => [kind, id];
}

class LetterSetEntry extends Equatable {
  const LetterSetEntry({required this.id, required this.title, required this.letterCount, required this.wordCount});

  factory LetterSetEntry.fromJson(Object? json) {
    final map = json! as Json;
    return LetterSetEntry(
      id: map['id']! as String,
      title: LocalText.fromJson(map['title']),
      letterCount: map['letters']! as int,
      wordCount: map['words']! as int,
    );
  }

  final String id;
  final LocalText title;
  final int letterCount;
  final int wordCount;

  @override
  List<Object?> get props => [id, title, letterCount, wordCount];
}

/// The course index: every lesson and letter set, and the path that orders them.
class Course extends Equatable {
  /// Without a [path], the path is the lessons in order.
  Course(this.lessons, {this.letterSets = const [], List<PathItem>? path})
    : path = path ?? [for (final lesson in lessons) PathItem(PathKind.lesson, lesson.id)];

  factory Course.fromJson(Object? json) {
    final map = json! as Json;
    final path = map['path'] as List<Object?>?;
    return Course(
      [for (final entry in map['lessons']! as List<Object?>) LessonEntry.fromJson(entry)],
      letterSets: [for (final entry in map['letters'] as List<Object?>? ?? const []) LetterSetEntry.fromJson(entry)],
      path: path == null ? null : [for (final item in path) PathItem.fromJson(item)],
    );
  }

  final List<LessonEntry> lessons;
  final List<LetterSetEntry> letterSets;

  /// Lessons and letter sets in the order the course path draws them; each opens when the one before is done.
  final List<PathItem> path;

  @override
  List<Object?> get props => [lessons, letterSets, path];
}

/// A letter or vowel sign the Letters course teaches.
class LetterItem extends Equatable {
  const LetterItem({required this.si, required this.ta, required this.en});

  factory LetterItem.fromJson(Object? json) {
    final map = json! as Json;
    return LetterItem(si: map['si']! as String, ta: map['ta']! as String, en: map['en']! as String);
  }

  /// The letter as shown: a vowel, a consonant, or a vowel sign on the consonant that carries it.
  final String si;

  /// The same sound in Tamil letters (with the small marks) and in English letters.
  final String ta;
  final String en;

  @override
  List<Object?> get props => [si, ta, en];
}

/// A set of the Letters course: its letters, then the real sign words they unlock.
class LetterSet extends Equatable {
  const LetterSet({required this.id, required this.title, required this.letters, required this.words});

  factory LetterSet.fromJson(Object? json) {
    final map = json! as Json;
    return LetterSet(
      id: map['id']! as String,
      title: LocalText.fromJson(map['title']),
      letters: [for (final letter in map['letters']! as List<Object?>) LetterItem.fromJson(letter)],
      words: [for (final word in map['words']! as List<Object?>) Phrase.fromJson(word)],
    );
  }

  final String id;
  final LocalText title;
  final List<LetterItem> letters;

  /// What boards say, in written Sinhala, each voiced by the narrator like a lesson's phrases.
  final List<Phrase> words;

  @override
  List<Object?> get props => [id, title, letters, words];
}

/// The kind of board a sign is drawn on; each kind has its own shape and colours in the app.
enum SignKind { bus, street, shop, office, notice }

/// A board Read the sign draws, showing one sign word.
class Sign extends Equatable {
  const Sign({required this.id, required this.kind, required this.word, this.extra});

  factory Sign.fromJson(Object? json) {
    final map = json! as Json;
    return Sign(
      id: map['id']! as String,
      kind: SignKind.values.byName(map['kind']! as String),
      word: map['word']! as String,
      extra: map['extra'] as String?,
    );
  }

  final String id;
  final SignKind kind;

  /// The id of the sign word it shows.
  final String word;

  /// A second line some boards carry, such as a bus's route number.
  final String? extra;

  @override
  List<Object?> get props => [id, kind, word, extra];
}

/// Where lessons come from. The app reads the packed JSON in its assets.
abstract interface class ContentRepository {
  Future<Course> course();

  Future<Lesson> lesson(String id);

  Future<LetterSet> letterSet(String id);

  /// Every board Read the sign draws.
  Future<List<Sign>> signs();

  /// A phrase by id, from the lesson that teaches it, or a sign word from its letter set.
  Future<Phrase> phrase(String id);
}

class AssetContentRepository implements ContentRepository {
  AssetContentRepository({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;
  Course? _course;
  final _lessons = <String, Lesson>{};
  final _sets = <String, LetterSet>{};
  List<Sign>? _signs;

  @override
  Future<Course> course() async =>
      _course ??= Course.fromJson(jsonDecode(await _bundle.loadString('assets/content/index.json')));

  @override
  Future<Lesson> lesson(String id) async =>
      _lessons[id] ??= Lesson.fromJson(jsonDecode(await _bundle.loadString('assets/content/lessons/$id.json')));

  @override
  Future<LetterSet> letterSet(String id) async =>
      _sets[id] ??= LetterSet.fromJson(jsonDecode(await _bundle.loadString('assets/content/letters/$id.json')));

  @override
  Future<List<Sign>> signs() async {
    if (_signs case final signs?) return signs;
    final json = jsonDecode(await _bundle.loadString('assets/content/signs.json'))! as Json;
    return _signs ??= [for (final sign in json['signs']! as List<Object?>) Sign.fromJson(sign)];
  }

  @override
  Future<Phrase> phrase(String id) async {
    final owner = id.substring(0, id.indexOf('.'));
    final sets = (await course()).letterSets;
    final phrases = sets.any((set) => set.id == owner) ? (await letterSet(owner)).words : (await lesson(owner)).phrases;
    return phrases.firstWhere((phrase) => phrase.id == id);
  }
}
