import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/app/theme.dart';
import 'package:kiyo/core/content/content.dart';
import 'package:kiyo/features/signs/sign_board.dart';
import 'package:kiyo/l10n/app_localizations.dart';

import '../../support/art_harness.dart';
import '../../ui/ui_harness.dart';
import 'reading_samples.dart';

void main() {
  setUpAll(loadFonts);

  const phone = Size(412, 915);

  /// Every kind of board, with the word each sample shows on it.
  const kinds = [
    (Words.colombo, Boards.colomboBus),
    (Words.galleRoad, Boards.galleRoad),
    (Words.bakery, Boards.bakery),
    (Words.postOffice, Boards.postOffice),
    (Words.exit, null),
  ];

  Future<void> showBoard(
    WidgetTester tester,
    Phrase word,
    Sign? sign, {
    String language = 'ta',
    double textScale = 1,
    bool dark = false,
    Size size = phone,
  }) async {
    usePhone(tester, size);
    await tester.pumpWidget(
      onPage(
        SignBoard(word: word, sign: sign),
        locale: Locale(language),
        textScale: textScale,
        dark: dark,
        padding: const EdgeInsets.all(KiyoShape.gutter),
      ),
    );
    // The app cross-fades a new theme in.
    await tester.pump(const Duration(seconds: 1));
  }

  Text wordsOn(WidgetTester tester, Phrase word) => tester.widget<Text>(find.text(word.si));

  /// Expects [word] laid out within its board, on no more lines than it has words, nothing cut off.
  void fits(WidgetTester tester, Phrase word) {
    expect(tester.takeException(), isNull);
    final board = tester.getRect(find.byType(SignBoard));
    final text = tester.getRect(find.text(word.si));
    expect(text.left, greaterThanOrEqualTo(board.left), reason: word.lettersEn);
    expect(text.right, lessThanOrEqualTo(board.right), reason: word.lettersEn);
    expect(text.top, greaterThanOrEqualTo(board.top), reason: word.lettersEn);
    expect(text.bottom, lessThanOrEqualTo(board.bottom), reason: word.lettersEn);
    expect(lineCount(tester, find.text(word.si)), lessThanOrEqualTo(wordCount(word.si)), reason: word.lettersEn);
    expect(tester.renderObject<RenderParagraph>(find.text(word.si)).didExceedMaxLines, isFalse);
  }

  testWidgets('each kind draws its word and names itself to screen readers, in Tamil and English', (tester) async {
    final semantics = tester.ensureSemantics();
    for (final language in ['ta', 'en']) {
      final l = lookupAppLocalizations(Locale(language));
      for (final (word, sign) in kinds) {
        await showBoard(tester, word, sign, language: language);
        final kind = switch (sign?.kind) {
          SignKind.bus => '${l.signBus}, ${l.signRoute(sign!.extra!)}',
          SignKind.street => l.signStreet,
          SignKind.shop => l.signShop,
          SignKind.office => l.signOffice,
          SignKind.notice || null => l.signNotice,
        };
        final second = sign?.kind == SignKind.bus ? null : sign?.extra;
        expect(find.text(word.si), findsOneWidget);
        expect(find.bySemanticsLabel([kind, word.si, ?second].join(', ')), findsOneWidget, reason: word.lettersEn);
        fits(tester, word);
      }
    }
    semantics.dispose();
  });

  testWidgets('a bus carries its route number in a box of its own, left of the name; other boards a second line', (
    tester,
  ) async {
    await showBoard(tester, Words.colombo, Boards.colomboBus);
    final route = tester.getRect(find.text(Boards.colomboBus.extra!));
    expect(route.right, lessThan(tester.getRect(find.text(Words.colombo.si)).left));

    await showBoard(tester, Words.jaffna, Boards.jaffnaBus);
    expect(tester.takeException(), isNull);
    expect(find.text(Words.jaffna.si), findsOneWidget, reason: 'a bus without a route number');

    await showBoard(tester, Words.galleRoad, Boards.galleRoad);
    final second = tester.getRect(find.text(Boards.galleRoad.extra!));
    expect(second.top, greaterThanOrEqualTo(tester.getRect(find.text(Words.galleRoad.si)).bottom));
  });

  testWidgets('a word with no board goes on a plain notice', (tester) async {
    expect(const SignBoard(word: Words.exit).kind, SignKind.notice);
    expect(const SignBoard(word: Words.colombo, sign: Boards.colomboBus).kind, SignKind.bus);
  });

  testWidgets('on a small phone, a long name shrinks onto one line, and a long name of words breaks between them', (
    tester,
  ) async {
    await showBoard(tester, Words.colombo, Boards.colomboBus, size: smallPhone);
    final short = wordsOn(tester, Words.colombo).style!.fontSize!;

    for (final sign in [Boards.tissaBus, Boards.tissaStreet]) {
      await showBoard(tester, Words.tissamaharama, sign, size: smallPhone);
      fits(tester, Words.tissamaharama);
      expect(lineCount(tester, find.text(Words.tissamaharama.si)), 1);
    }
    await showBoard(tester, Words.tissamaharama, Boards.tissaBus, size: smallPhone);
    expect(wordsOn(tester, Words.tissamaharama).style!.fontSize, lessThan(short), reason: 'shrunk to fit');

    await showBoard(tester, Words.kotte, Boards.kotteBus, size: smallPhone);
    fits(tester, Words.kotte);
    expect(lineCount(tester, find.text(Words.kotte.si)), 2);

    await showBoard(tester, Words.secretariat, Boards.secretariat, size: smallPhone);
    fits(tester, Words.secretariat);
  });

  testWidgets('at double text size on a small phone, the words grow where there is room and every board fits', (
    tester,
  ) async {
    await showBoard(tester, Words.exit, null, size: smallPhone);
    final normal = wordsOn(tester, Words.exit).style!.fontSize!;
    await showBoard(tester, Words.exit, null, size: smallPhone, textScale: 2);
    expect(wordsOn(tester, Words.exit).style!.fontSize, greaterThan(normal * 1.4));

    for (final (word, sign) in [...kinds, (Words.kotte, Boards.kotteBus), (Words.tissamaharama, Boards.tissaStreet)]) {
      await showBoard(tester, word, sign, size: smallPhone, textScale: 2);
      fits(tester, word);
    }
  });

  testWidgets('at night boards keep their own colours: dark words on the light notice, white on the street plate', (
    tester,
  ) async {
    for (final dark in [false, true]) {
      await showBoard(tester, Words.exit, null, dark: dark);
      fits(tester, Words.exit);
      expect(wordsOn(tester, Words.exit).style!.color, const Color(0xFF1B2E35));
      await showBoard(tester, Words.galleRoad, Boards.galleRoad, dark: dark);
      fits(tester, Words.galleRoad);
      expect(wordsOn(tester, Words.galleRoad).style!.color!.computeLuminance(), greaterThan(0.85));
    }
  });
}
