import 'dart:convert';

import 'package:flutter/services.dart';

import 'package:kiyo/core/content/content.dart';

/// A small Letters course over the real lessons, for tests written apart from the real letter sets: two sets on the
/// path and boards for some of their words. The first set has too few words to fill a sign's options by itself, as an
/// early set will. Its letters and words are plain stand-ins, not Sinhala; a letter written after its carrier k stands
/// for a vowel sign shown on ka.
abstract final class LettersFixture {
  static const first = 'letters-1';
  static const second = 'letters-2';

  /// The course path the fixture's index gives.
  static const path = [
    PathItem(PathKind.lesson, 'hello'),
    PathItem(PathKind.letters, first),
    PathItem(PathKind.lesson, 'about-me'),
    PathItem(PathKind.letters, second),
    PathItem(PathKind.lesson, 'numbers'),
    PathItem(PathKind.lesson, 'money'),
  ];

  static final Map<String, Map<String, Object?>> sets = {
    first: _set(
      first,
      'First letters',
      letters: [
        _letter('a', 'a'),
        _letter('m', 'm'),
        _letter('t', 't'),
        _letter('kA', 'kaa'),
        _letter('r', 'r'),
        // Taught, but in none of the set's words.
        _letter('u', 'u'),
      ],
      words: [_word(first, 'matara', 'mAtara', 'Matara'), _word(first, 'tara', 'tara', 'Bus stop')],
    ),
    second: _set(
      second,
      'More letters',
      letters: [
        _letter('g', 'g'),
        _letter('l', 'l'),
        // The same sound as g, as an aspirated letter has.
        _letter('G', 'g'),
        _letter('kI', 'kii'),
      ],
      words: [
        _word(second, 'galla', 'galla', 'Galle'),
        _word(second, 'gila', 'gIla', 'Post office'),
        // Two words that mean the same.
        _word(second, 'lama', 'lama', 'Exit'),
        _word(second, 'rata', 'rata', 'Exit'),
      ],
    ),
  };

  static const signs = [
    {'id': 'bus-matara', 'kind': 'bus', 'word': '$first.matara', 'extra': '2'},
    {'id': 'street-matara', 'kind': 'street', 'word': '$first.matara'},
    {'id': 'shop-tara', 'kind': 'shop', 'word': '$first.tara'},
    {'id': 'office-gila', 'kind': 'office', 'word': '$second.gila'},
  ];

  /// The ids of [set]'s words.
  static List<String> wordsOf(String set) => [
    for (final word in sets[set]!['words']! as List<Object?>) (word! as Map<String, Object?>)['id']! as String,
  ];

  static Map<String, Object?> _set(
    String id,
    String title, {
    required List<Map<String, Object?>> letters,
    required List<Map<String, Object?>> words,
  }) => {
    'id': id,
    'title': {'ta': 'ta $title', 'en': title},
    'letters': letters,
    'words': words,
  };

  static Map<String, Object?> _letter(String si, String en) => {'si': si, 'ta': 'ta-$en', 'en': en};

  static Map<String, Object?> _word(String set, String slug, String si, String en) => {
    'id': '$set.$slug',
    'si': si,
    'ta': 'ta-$slug',
    'en': en,
    'letters': {'ta': 'ta-$si', 'en': si},
    'clips': {
      'f2': {'file': 'audio/f2/$set.$slug.ogg', 'ms': 900, 'mouth': '012332100'},
    },
  };
}

/// The app's assets with [LettersFixture] in place of the packed letter sets and signs, and the course index given
/// its sets and path. Read fresh each time, like the app harness's FreshAssets.
class LettersBundle extends AssetBundle {
  @override
  Future<ByteData> load(String key) async {
    final text = await _fixture(key);
    return text == null ? rootBundle.load(key) : ByteData.sublistView(utf8.encode(text));
  }

  @override
  Future<T> loadStructuredData<T>(String key, Future<T> Function(String value) parser) async =>
      parser(await loadString(key));

  Future<String?> _fixture(String key) async {
    const content = 'assets/content';
    if (key == '$content/index.json') {
      final real = await rootBundle.load(key);
      final index = jsonDecode(utf8.decode(real.buffer.asUint8List(real.offsetInBytes, real.lengthInBytes)))! as Json;
      return jsonEncode({
        ...index,
        'letters': [
          for (final set in LettersFixture.sets.values)
            {
              'id': set['id'],
              'title': set['title'],
              'letters': (set['letters']! as List<Object?>).length,
              'words': (set['words']! as List<Object?>).length,
            },
        ],
        'path': [
          for (final item in LettersFixture.path) {'kind': item.kind.name, 'id': item.id},
        ],
      });
    }
    if (key == '$content/signs.json') return jsonEncode({'version': 1, 'signs': LettersFixture.signs});
    for (final MapEntry(key: id, value: set) in LettersFixture.sets.entries) {
      if (key == '$content/letters/$id.json') return jsonEncode(set);
    }
    return null;
  }
}

/// The real lessons with [LettersFixture]'s letter sets and signs, read ahead so sessions on fake time never wait on
/// the asset bundle.
Future<AssetContentRepository> lettersContent() async {
  final content = AssetContentRepository(bundle: LettersBundle());
  final course = await content.course();
  for (final entry in course.lessons) {
    await content.lesson(entry.id);
  }
  for (final set in course.letterSets) {
    await content.letterSet(set.id);
  }
  await content.signs();
  return content;
}
