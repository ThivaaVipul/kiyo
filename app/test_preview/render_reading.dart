// Renders the letter set practice for checking by eye, on a 412 x 915 phone, into
// test_preview/out/lesson/practice_pick_letter*.png and practice_read_sign*.png: before and after a right answer,
// a wrong one in English, and double text size on a small phone. Not part of the test suite. From app/:
//   flutter test test_preview/render_reading.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/core/content/content.dart';
import 'package:kiyo/features/lesson/exercises.dart';

import '../test/features/lesson/practice/practice_harness.dart';
import '../test/features/lesson/practice/reading_harness.dart';
import '../test/features/signs/reading_samples.dart';
import '../test/support/art_harness.dart';
import '../test/ui/ui_harness.dart';

const _out = 'test_preview/out/lesson';
const _phone = Size(412, 915);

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

/// Runs the clock [ms] on, a 30 fps frame at a time, as a phone would.
Future<void> _run(WidgetTester tester, int ms) async {
  for (var i = 0; i < ms * fps ~/ 1000; i++) {
    await tester.pump(frameTime(1));
  }
}

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pump();
  await tester.tap(target);
  await _run(tester, 200);
}

Future<void> _check(WidgetTester tester) => _tap(tester, find.byKey(const ValueKey('check')));

Future<Reading> _open(WidgetTester tester, {Size size = _phone}) async {
  usePhone(tester, size);
  final reading = Reading();
  await reading.open(tester);
  return reading;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(loadFonts);

  testWidgets('pick the letter, before and after a right answer', (tester) async {
    final reading = await _open(tester);
    final pick = await reading.reach<PickLetter>(where: (q) => q.phrase.si == Letters.gaee.si);
    await tester.pumpWidget(practiceScreen(reading.cubit, motion: true));
    await _run(tester, 400);
    await _shoot(tester, 'practice_pick_letter');
    await _tap(tester, option(reading.state, pick.answer));
    await _check(tester);
    await _run(tester, 700);
    await _shoot(tester, 'practice_pick_letter_right');
  });

  testWidgets('pick the letter, a wrong pick in English', (tester) async {
    final reading = await _open(tester);
    final pick = await reading.reach<PickLetter>(where: (q) => q.phrase.si == Letters.ka.si);
    await tester.pumpWidget(practiceScreen(reading.cubit, language: 'en', motion: true));
    await _run(tester, 400);
    await _tap(tester, option(reading.state, pick.answer == 0 ? 1 : 0));
    await _check(tester);
    await _run(tester, 700);
    await _shoot(tester, 'practice_pick_letter_wrong_en');
  });

  testWidgets('read the sign on a bus, before and after a right answer', (tester) async {
    final reading = await _open(tester);
    final read = await reading.reach<ReadSign>(where: (q) => q.sign?.kind == SignKind.bus);
    await tester.pumpWidget(practiceScreen(reading.cubit, motion: true));
    await _run(tester, 400);
    await _shoot(tester, 'practice_read_sign');
    await _tap(tester, option(reading.state, read.answer));
    await _check(tester);
    await _run(tester, 700);
    await _shoot(tester, 'practice_read_sign_right');
  });

  testWidgets('read the sign on a notice, a wrong pick in English', (tester) async {
    final reading = await _open(tester);
    final read = await reading.reach<ReadSign>(where: (q) => q.sign == null);
    await tester.pumpWidget(practiceScreen(reading.cubit, language: 'en', motion: true));
    await _run(tester, 400);
    await _tap(tester, option(reading.state, read.answer == 0 ? 1 : 0));
    await _check(tester);
    await _run(tester, 700);
    await _shoot(tester, 'practice_read_sign_wrong_en');
  });

  testWidgets('read the sign on a street plate in Tamil at text scale 2', (tester) async {
    final reading = await _open(tester, size: smallPhone);
    await reading.reach<ReadSign>(where: (q) => q.sign?.kind == SignKind.street);
    await tester.pumpWidget(practiceScreen(reading.cubit, textScale: 2));
    await tester.pump();
    await _shoot(tester, 'practice_read_sign_x2');
  });
}
