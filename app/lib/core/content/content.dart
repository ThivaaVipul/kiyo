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

/// The course index: every lesson in order.
class Course extends Equatable {
  const Course(this.lessons);

  factory Course.fromJson(Object? json) {
    final map = json! as Json;
    return Course([for (final entry in map['lessons']! as List<Object?>) LessonEntry.fromJson(entry)]);
  }

  final List<LessonEntry> lessons;

  @override
  List<Object?> get props => [lessons];
}

/// Where lessons come from. The app reads the packed JSON in its assets.
abstract interface class ContentRepository {
  Future<Course> course();

  Future<Lesson> lesson(String id);

  /// A phrase by id, from the lesson that teaches it.
  Future<Phrase> phrase(String id);
}

class AssetContentRepository implements ContentRepository {
  AssetContentRepository({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;
  Course? _course;
  final _lessons = <String, Lesson>{};

  @override
  Future<Course> course() async =>
      _course ??= Course.fromJson(jsonDecode(await _bundle.loadString('assets/content/index.json')));

  @override
  Future<Lesson> lesson(String id) async =>
      _lessons[id] ??= Lesson.fromJson(jsonDecode(await _bundle.loadString('assets/content/lessons/$id.json')));

  @override
  Future<Phrase> phrase(String id) async {
    final owner = await lesson(id.substring(0, id.indexOf('.')));
    return owner.phrases.firstWhere((phrase) => phrase.id == id);
  }
}
