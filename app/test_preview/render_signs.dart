// Renders the sign boards for checking by eye into test_preview/out/signs/: every kind in light and dark, and long
// names (one long word, one of three words) at normal and double text size. Not part of the test suite. From app/:
//   flutter test test_preview/render_signs.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/core/content/content.dart';
import 'package:kiyo/features/signs/sign_board.dart';

import '../test/features/signs/reading_samples.dart';
import '../test/support/art_harness.dart';
import '../test/ui/ui_harness.dart';

const _out = 'test_preview/out/signs';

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

/// The boards one under another, as wide as a 412 phone's content.
Widget _sheet(List<(Phrase, Sign?)> boards) => Column(
  mainAxisSize: MainAxisSize.min,
  children: [
    for (final (word, sign) in boards) ...[SignBoard(word: word, sign: sign), const SizedBox(height: 22)],
  ],
);

const _kinds = [
  (Words.colombo, Boards.colomboBus),
  (Words.galleRoad, Boards.galleRoad),
  (Words.bakery, Boards.bakery),
  (Words.postOffice, Boards.postOffice),
  (Words.exit, null),
];

const _long = [
  (Words.tissamaharama, Boards.tissaBus),
  (Words.kotte, Boards.kotteBus),
  (Words.tissamaharama, Boards.tissaStreet),
  (Words.secretariat, Boards.secretariat),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(loadFonts);

  testWidgets('every kind, light and dark', (tester) async {
    for (final dark in [false, true]) {
      await showKit(tester, _sheet(_kinds), size: const Size(412, 900), dark: dark, alignment: Alignment.topCenter);
      // The app cross-fades a new theme in.
      await tester.pump(const Duration(seconds: 1));
      await _shoot(tester, dark ? 'kinds_dark' : 'kinds');
    }
  });

  testWidgets('long names, then double text size on a small phone', (tester) async {
    await showKit(tester, _sheet(_long), size: const Size(412, 800), alignment: Alignment.topCenter);
    await tester.pump();
    await _shoot(tester, 'long');
    await showKit(
      tester,
      _sheet([_kinds.first, _long[1], _kinds.last]),
      size: const Size(360, 880),
      textScale: 2,
      alignment: Alignment.topCenter,
    );
    await tester.pump();
    await _shoot(tester, 'large_text');
  });
}
