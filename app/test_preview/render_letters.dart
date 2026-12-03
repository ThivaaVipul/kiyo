// Renders the letter cards for checking by eye into test_preview/out/letters/: cards with their words in Tamil,
// in English at night, and at double text size on a small phone. Not part of the test suite. From app/:
//   flutter test test_preview/render_letters.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/features/letters/widgets/letter_card.dart';

import '../test/features/signs/reading_samples.dart';
import '../test/support/art_harness.dart';
import '../test/ui/ui_harness.dart';

const _out = 'test_preview/out/letters';

Future<void> _shoot(WidgetTester tester, String name) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(captureKey));
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: pixelRatio);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final file = File('$_out/$name.png')..parent.createSync(recursive: true);
    await file.writeAsBytes(data!.buffer.asUint8List());
  });
}

Widget _cards(List<Widget> cards) => Column(
  mainAxisSize: MainAxisSize.min,
  crossAxisAlignment: CrossAxisAlignment.stretch,
  children: [
    for (final card in cards) ...[card, const SizedBox(height: 20)],
  ],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(loadFonts);

  testWidgets('a voiced letter and a sign on ka, with their words, in Tamil', (tester) async {
    await showKit(
      tester,
      _cards([
        const LetterCard(letter: Letters.ga, example: Words.galle),
        const LetterCard(letter: Letters.kaa, example: Words.matara),
      ]),
      size: const Size(412, 915),
      alignment: Alignment.topCenter,
    );
    await tester.pump();
    await _shoot(tester, 'cards_ta');
  });

  testWidgets('an "ae" letter with its word, and one with both marks and no word, in English at night', (tester) async {
    usePhone(tester, const Size(412, 915));
    await tester.pumpWidget(
      onPage(
        _cards([const LetterCard(letter: Letters.ae, example: Words.entrance), const LetterCard(letter: Letters.gaee)]),
        locale: const Locale('en'),
        dark: true,
        alignment: Alignment.topCenter,
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    await _shoot(tester, 'cards_en_dark');
  });

  testWidgets('a wide letter at double text size on a small phone', (tester) async {
    await showKit(
      tester,
      const LetterCard(letter: Letters.kau, example: Words.secretariat),
      size: const Size(360, 760),
      textScale: 2,
      alignment: Alignment.topCenter,
    );
    await tester.pump();
    await _shoot(tester, 'card_x2');
  });
}
