import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/app/theme.dart';
import 'package:kiyo/features/lesson/widgets/lesson_kit.dart';
import 'package:kiyo/features/letters/widgets/letter_card.dart';

import '../../../ui/ui_harness.dart';
import '../../signs/reading_samples.dart';

void main() {
  setUpAll(loadFonts);

  const phone = Size(412, 915);
  final voiced = String.fromCharCode(0xB3);
  final ae = String.fromCharCode(0x1D43);
  final raisedA = String.fromCharCode(0xAA);

  /// The runs of [word]'s line on the card that are picked out.
  List<String> picked(WidgetTester tester, String word, Color color) {
    final text = tester.widget<Text>(find.text(word)).textSpan! as TextSpan;
    return [
      for (final run in text.children!.cast<TextSpan>())
        if (run.style?.color == color) run.text!,
    ];
  }

  group('letterRuns', () {
    test('picks out the whole letters where the letter appears, signs and all', () {
      final galle = Words.galle.si;
      expect(letterRuns(galle, Letters.ga.si), [(galle.substring(0, 2), true), (galle.substring(2), false)]);
      final mother = Words.mother.si;
      // Both ma, the one with the vowel killer and the one with the long a.
      expect(letterRuns(mother, Letters.ma.si), [(mother.substring(0, 1), false), (mother.substring(1), true)]);
    });

    test('a sign taught on ka is picked out wherever it sits, on its own letter', () {
      final matara = Words.matara.si;
      expect(letterRuns(matara, Letters.kaa.si), [(matara.substring(0, 2), true), (matara.substring(2), false)]);
      final galle = Words.galle.si;
      expect(letterRuns(galle, Letters.k.si), [
        (galle.substring(0, 2), false),
        (galle.substring(2, 4), true),
        (galle.substring(4), false),
      ]);
    });

    test('a word without the letter has nothing picked out', () {
      expect(letterRuns(Words.colombo.si, Letters.ga.si), [(Words.colombo.si, false)]);
      expect(letterRuns('', Letters.ga.si), isEmpty);
    });
  });

  testWidgets('the letter on its tile, its Tamil letter with the mark small, its English letters, and a word', (
    tester,
  ) async {
    await showKit(
      tester,
      const LetterCard(letter: Letters.ga, example: Words.galle),
      size: phone,
    );
    expect(tester.widget<LetterTile>(find.byType(LetterTile)).letter, Letters.ga.si);
    expect(find.text(Letters.ga.si), findsOneWidget);

    final tamil = tester.widget<Text>(find.text(Letters.ga.ta)).textSpan! as TextSpan;
    final mark = tamil.children!.cast<TextSpan>().singleWhere((run) => run.text == voiced);
    expect(mark.style!.fontSize, lessThan(tamil.style!.fontSize!));
    expect(find.text(Letters.ga.en), findsOneWidget);

    expect(picked(tester, Words.galle.si, KiyoColors.light.coral.ink), [Words.galle.si.substring(0, 2)]);
    expect(find.text(Words.galle.meaning.ta), findsOneWidget);
    expect(find.byType(Dashes), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an "ae" letter in English: its mark drawn as a raised a, the word and its meaning in English', (
    tester,
  ) async {
    await tester.pumpWidget(
      onPage(
        const LetterCard(letter: Letters.ae, example: Words.entrance),
        locale: const Locale('en'),
      ),
    );
    final tamil = tester.widget<Text>(find.text(Letters.ae.ta)).textSpan! as TextSpan;
    final mark = tamil.children!.cast<TextSpan>().singleWhere((run) => run.text == raisedA);
    expect(mark.semanticsLabel, ae);
    expect(find.text(Letters.ae.en), findsOneWidget);
    expect(picked(tester, Words.entrance.si, KiyoColors.light.coral.ink), [Words.entrance.si.substring(0, 1)]);
    expect(find.text(Words.entrance.meaning.en), findsOneWidget);
    expect(find.text(Words.entrance.meaning.ta), findsNothing);
  });

  testWidgets('without a word, only the letter and its sounds', (tester) async {
    await showKit(tester, const LetterCard(letter: Letters.gaee), size: phone);
    expect(find.text(Letters.gaee.si), findsOneWidget);
    expect(find.text(Letters.gaee.ta), findsOneWidget);
    expect(find.byType(Dashes), findsNothing);
    final card = tester.getRect(find.byType(LetterCard));
    expect(card.height, lessThan(phone.height / 2), reason: 'the card hugs what it shows');
  });

  testWidgets('at night the picked-out letter takes the night coral', (tester) async {
    await showKit(
      tester,
      const LetterCard(letter: Letters.kaa, example: Words.matara),
      size: phone,
      dark: true,
    );
    await tester.pump(const Duration(seconds: 1));
    expect(picked(tester, Words.matara.si, KiyoColors.dark.coral.ink), [Words.matara.si.substring(0, 2)]);
  });

  testWidgets('at double text size on a small phone, a wide letter and a long word fit, nothing split', (tester) async {
    await showKit(
      tester,
      const SingleChildScrollView(
        child: LetterCard(letter: Letters.kau, example: Words.secretariat),
      ),
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
    final card = tester.getRect(find.byType(LetterCard));
    for (final text in [Letters.kau.si, Letters.kau.en, Words.secretariat.meaning.ta]) {
      final rect = tester.getRect(find.text(text));
      expect(rect.left >= card.left && rect.right <= card.right, isTrue, reason: text);
      expect(lineCount(tester, find.text(text)), lessThanOrEqualTo(wordCount(text)), reason: text);
    }
    expect(lineCount(tester, find.text(Words.secretariat.si)), 1, reason: 'the word shrinks onto its line');
    final word = tester.getRect(find.byType(FittedBox).last);
    expect(word.right, lessThanOrEqualTo(card.right));
  });
}
