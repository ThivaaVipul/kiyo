import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/core/content/content.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final content = AssetContentRepository();

  test('reads the course index in order', () async {
    final course = await content.course();
    expect(
      course.lessons.map((l) => l.id),
      containsAllInOrder([
        'hello',
        'about-me',
        'numbers',
        'money',
        'which-bus',
        'on-the-bus',
        'the-way',
        'three-wheeler',
      ]),
    );
    expect([for (final l in course.lessons) l.order], orderedEquals([for (final l in course.lessons) l.order]..sort()));
    expect(course.lessons.first.phraseCount, greaterThanOrEqualTo(6));
  });

  test('reads a lesson with its cast, dialogue and voiced phrases', () async {
    final lesson = await content.lesson('hello');
    expect(lesson.scene, isNotEmpty);
    expect(lesson.cast.keys, contains(lesson.narrator));
    for (final line in lesson.dialogue) {
      expect(lesson.cast.keys, contains(line.speaker));
    }
    for (final phrase in lesson.phrases) {
      expect(phrase.clips.keys, contains(lesson.cast[lesson.narrator]!.voice));
      expect(phrase.lettersTa, isNotEmpty);
      expect(RegExp(r'^[0-3]+$').hasMatch(phrase.clips.values.first.mouth), isTrue);
    }
  });

  test('finds a phrase through the lesson that teaches it', () async {
    final hello = await content.lesson('hello');
    final phrase = await content.phrase(hello.phrases.first.id);
    expect(phrase, hello.phrases.first);
    expect(phrase.lessonId, 'hello');
  });

  group('letters and signs', () {
    Map<String, Object?> lesson(String id, int order) => {
      'id': id,
      'unit': 'u',
      'order': order,
      'title': {'ta': id, 'en': id},
      'phrases': 6,
    };

    test('a course without a path walks its lessons in order', () {
      final course = Course.fromJson({
        'lessons': [lesson('one', 1), lesson('two', 2)],
      });
      expect(course.path, const [PathItem(PathKind.lesson, 'one'), PathItem(PathKind.lesson, 'two')]);
      expect(course.letterSets, isEmpty);
    });

    test('a course path mixes lessons and letter sets', () {
      final course = Course.fromJson({
        'lessons': [lesson('one', 1)],
        'letters': [
          {
            'id': 'letters-1',
            'title': {'ta': 'ta', 'en': 'en'},
            'letters': 5,
            'words': 2,
          },
        ],
        'path': [
          {'kind': 'lesson', 'id': 'one'},
          {'kind': 'letters', 'id': 'letters-1'},
        ],
      });
      expect(course.path.last, const PathItem(PathKind.letters, 'letters-1'));
      expect(course.letterSets.single.letterCount, 5);
    });

    test('a letter set carries its letters and words, a sign its board', () {
      final set = LetterSet.fromJson({
        'id': 'letters-1',
        'title': {'ta': 'ta', 'en': 'en'},
        'letters': [
          {'si': 'si-a', 'ta': 'ta-a', 'en': 'a'},
        ],
        'words': [
          {
            'id': 'letters-1.word',
            'si': 'si-word',
            'ta': 'ta-word',
            'en': 'Word',
            'letters': {'ta': 'ta', 'en': 'en'},
          },
        ],
      });
      expect(set.letters.single.en, 'a');
      expect(set.words.single.lessonId, 'letters-1');
      final sign = Sign.fromJson({'id': 'bus-1', 'kind': 'bus', 'word': 'letters-1.word', 'extra': '138'});
      expect((sign.kind, sign.extra), (SignKind.bus, '138'));
    });
  });

  test('tamil first, english on request', () {
    const text = LocalText(ta: 'ta-text', en: 'en-text');
    expect(text.of('ta'), 'ta-text');
    expect(text.of('en'), 'en-text');
  });
}
