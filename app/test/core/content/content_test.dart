import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/core/content/content.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final content = AssetContentRepository();

  test('reads the course index in order', () async {
    final course = await content.course();
    expect(course.lessons.map((l) => l.id), ['hello', 'about-me', 'numbers', 'money']);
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

  test('tamil first, english on request', () {
    const text = LocalText(ta: 'ta-text', en: 'en-text');
    expect(text.of('ta'), 'ta-text');
    expect(text.of('en'), 'en-text');
  });
}
