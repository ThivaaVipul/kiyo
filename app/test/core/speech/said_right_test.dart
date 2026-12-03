import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/core/content/content.dart';
import 'package:kiyo/core/speech/said_right.dart';
import 'package:kiyo/features/lesson/exercises.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // "Give me a tea": folded to 11 code points, so up to 3 edits pass.
  const tea = '\u0db8\u0da7 \u0dad\u0dda \u0d91\u0d9a\u0d9a\u0dca \u0daf\u0dd9\u0db1\u0dca\u0db1';

  group('a guess is right', () {
    test('when it says the phrase', () {
      expect(saidRight(tea, [tea]), isTrue);
    });

    test('whatever its spacing, punctuation, joiners, digits and Latin letters', () {
      expect(
        saidRight(tea, ['\u0db8\u0da7 \u0dad\u0dda \u0d91\u0d9a\u0d9a\u0dca\u0daf\u0dd9\u0db1\u0dca\u0db1']),
        isTrue,
      );
      expect(
        saidRight(tea, ['\u0db8\u0da7, \u0dad\u0dda \u0d91\u0d9a\u0d9a\u0dca \u0daf\u0dd9\u0db1\u0dca\u0db1.']),
        isTrue,
      );
      expect(saidRight(tea, ['\u0db8\u0da7 \u0dad\u0dda 1\u0d9a\u0dca \u0daf\u0dd9\u0db1\u0dca\u0db1']), isTrue);
      expect(saidRight(tea, ['\u0db8\u0da7 tea \u0d91\u0d9a\u0d9a\u0dca \u0daf\u0dd9\u0db1\u0dca\u0db1']), isTrue);
      expect(foldSpeech('\u0dc1\u0dca\u200d\u0dbb\u0dd3'), foldSpeech('\u0dc1\u0dca\u0dbb\u0dd3'));
    });

    test('with long and short vowels mixed up', () {
      expect(
        saidRight('\u0dc3\u0dca\u0dad\u0dd6\u0dad\u0dd2\u0dba\u0dd2', [
          '\u0dc3\u0dca\u0dad\u0dd4\u0dad\u0dd2\u0dba\u0dd2',
        ]),
        isTrue,
      );
      expect(
        saidRight('\u0d86\u0dba\u0dd4\u0db6\u0ddd\u0dc0\u0db1\u0dca', [
          '\u0d85\u0dba\u0dd4\u0db6\u0ddc\u0dc0\u0db1\u0dca',
        ]),
        isTrue,
      );
      expect(foldSpeech('\u0d9a\u0dd1\u0db8'), foldSpeech('\u0d9a\u0dd0\u0db8'));
      expect(foldSpeech('\u0d92\u0d9a'), foldSpeech('\u0d91\u0d9a'));
    });

    test('with letters said alike written either way', () {
      expect(foldSpeech('\u0dae'), foldSpeech('\u0dad'));
      expect(foldSpeech('\u0db7'), foldSpeech('\u0db6'));
      expect(foldSpeech('\u0dab'), foldSpeech('\u0db1'));
      expect(foldSpeech('\u0dc5'), foldSpeech('\u0dbd'));
      expect(foldSpeech('\u0dc1'), foldSpeech('\u0dc3'));
      expect(foldSpeech('\u0dc2'), foldSpeech('\u0dc3'));
    });

    test('with a half-nasal written plain or apart', () {
      expect(foldSpeech('\u0daf\u0db9\u0dd4\u0dbd\u0dca\u0dbd'), foldSpeech('\u0daf\u0db6\u0dd4\u0dbd\u0dca\u0dbd'));
      expect(
        saidRight('\u0daf\u0db9\u0dd4\u0dbd\u0dca\u0dbd', ['\u0daf\u0db8\u0dca\u0db6\u0dd4\u0dbd\u0dca\u0dbd']),
        isTrue,
      );
    });

    test('with a two-part vowel sign typed as its parts', () {
      expect(foldSpeech('\u0d9a\u0ddc'), foldSpeech('\u0d9a\u0dd9\u0dcf'));
      expect(foldSpeech('\u0d9a\u0ddd'), foldSpeech('\u0d9a\u0dd9\u0dcf\u0dca'));
      expect(foldSpeech('\u0d9a\u0dde'), foldSpeech('\u0d9a\u0dd9\u0ddf'));
    });

    test('with a slip or two', () {
      expect(
        saidRight(tea, ['\u0db8\u0da7 \u0dad\u0dda \u0d91\u0d9a\u0d9a\u0dca \u0daf\u0dd9\u0db1\u0dca\u0db1\u0dd9']),
        isTrue,
      );
      expect(saidRight(tea, ['\u0db8\u0da7 \u0dad\u0dda \u0daf\u0dd9\u0db1\u0dca\u0db1']), isTrue);
    });

    test('when any of the guesses says it', () {
      expect(saidRight(tea, ['\u0d9a\u0ddc\u0dc4\u0ddc\u0db8\u0daf', tea]), isTrue);
    });
  });

  group('a guess is wrong', () {
    test('when there is none, or nothing Sinhala in it', () {
      expect(saidRight(tea, []), isFalse);
      expect(saidRight(tea, ['']), isFalse);
      expect(saidRight(tea, ['hello']), isFalse);
      expect(saidRight('?', [tea]), isFalse);
    });

    test('when it says something else, or too little of it', () {
      expect(saidRight(tea, ['\u0d9a\u0ddc\u0dc4\u0ddc\u0db8\u0daf']), isFalse);
      expect(
        saidRight(tea, [
          '\u0db8\u0da7 \u0d9a\u0ddd\u0db4\u0dd2 \u0d91\u0d9a\u0d9a\u0dca \u0daf\u0dd9\u0db1\u0dca\u0db1',
        ]),
        isFalse,
      );
      expect(saidRight(tea, ['\u0db8\u0da7 \u0dad\u0dda \u0d91\u0d9a\u0d9a\u0dca']), isFalse);
    });

    test('when its vowels differ in quality, not length', () {
      expect(foldSpeech('\u0d9a\u0dd9'), isNot(foldSpeech('\u0d9a\u0ddc')));
      expect(foldSpeech('\u0d9a\u0dd0'), isNot(foldSpeech('\u0d9a\u0dd9')));
      expect(foldSpeech('\u0d9a\u0dd2'), isNot(foldSpeech('\u0d9a\u0dd4')));
    });
  });

  // Phrases one word apart (amounts of money, say or go slowly) may pass for each other: matching is lenient.
  test('every phrase a lesson can ask is right said, and passes for no other unless one word apart', () async {
    final content = AssetContentRepository();
    final course = await content.course();
    final askable = [
      for (final entry in course.lessons)
        for (final phrase in (await content.lesson(entry.id)).phrases)
          if (sentenceWords(phrase.si).length > 1) phrase,
    ];
    expect(askable, isNotEmpty);
    for (final phrase in askable) {
      expect(saidRight(phrase.si, [phrase.si]), isTrue, reason: phrase.id);
      expect(saidRight(phrase.si, [phrase.si.replaceAll(' ', '')]), isTrue, reason: phrase.id);
      for (final other in askable) {
        if (other.id == phrase.id || _oneWordApart(phrase.si, other.si)) continue;
        expect(saidRight(phrase.si, [other.si]), isFalse, reason: '${phrase.id} heard as ${other.id}');
      }
    }
  });
}

/// Whether [a] and [b] have the same number of words and differ in exactly one of them.
bool _oneWordApart(String a, String b) {
  final x = sentenceWords(a);
  final y = sentenceWords(b);
  return x.length == y.length &&
      [for (var i = 0; i < x.length; i++) x[i] != y[i]].where((differs) => differs).length == 1;
}
