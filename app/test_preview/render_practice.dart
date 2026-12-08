// Renders the practice stage for checking by eye, on a 412 x 915 phone, into
// test_preview/out/lesson/practice_*.png. Not part of the test suite. From app/:
//   flutter test test_preview/render_practice.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/core/speech/speech_check.dart';
import 'package:kiyo/features/lesson/exercises.dart';
import 'package:kiyo/features/lesson/widgets/cast.dart';

import '../test/features/lesson/practice/practice_harness.dart';
import '../test/features/lesson/session_helpers.dart';
import '../test/support/art_harness.dart';
import '../test/support/core_fakes.dart';
import '../test/ui/ui_harness.dart';

const _out = 'test_preview/out/lesson';
const _phone = Size(412, 915);

Future<void> _shoot(WidgetTester tester, String name) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(captureKey));
  final image = (await tester.runAsync(() => boundary.toImage(pixelRatio: pixelRatio)))!;
  await tester.runAsync(() async {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('$_out/$name.png')..parent.createSync(recursive: true);
    await file.writeAsBytes(data!.buffer.asUint8List());
  });
  image.dispose();
}

/// Runs the clock [ms] on, a 30 fps frame at a time, as a phone would.
Future<void> _run(WidgetTester tester, int ms) async {
  for (var i = 0; i < ms * fps ~/ 1000; i++) {
    await tester.pump(frameTime(1));
  }
}

/// Opens [lesson]'s practice with its cast drawn.
Future<Practice> _open(WidgetTester tester, {String lesson = 'hello', int seed = 1, FakeSpeechCheck? speech}) async {
  usePhone(tester, _phone);
  final practice = Practice(lesson: lesson, seed: seed, speech: speech);
  await practice.open(tester);
  await tester.runAsync(() async {
    for (final id in practice.state.lesson!.cast.keys) {
      await CastArt.load(id);
    }
  });
  return practice;
}

/// Brings [target] into view, taps it and lets the press play out.
Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pump();
  await tester.tap(target);
  await _run(tester, 200);
}

Future<void> _check(WidgetTester tester) => _tap(tester, find.byKey(const ValueKey('check')));

/// The first wrong option of a pick or reply question.
int _wrong(Exercise question) => switch (question) {
  PickMeaning(:final answer) ||
  PickReply(:final answer) ||
  PickLetter(:final answer) ||
  ReadSign(:final answer) => answer == 0 ? 1 : 0,
  BuildSentence() || SayPhrase() => throw ArgumentError('${question.runtimeType} has no options'),
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(loadFonts);

  testWidgets('pick the meaning, before and after a right answer', (tester) async {
    final practice = await _open(tester);
    final pick = await practice.reach<PickMeaning>(where: (q) => q.phrase.id == 'hello.ayubowan');
    await tester.pumpWidget(practiceScreen(practice.cubit, motion: true));
    await _run(tester, 800);
    await _shoot(tester, 'practice_pick_before');
    await _tap(tester, option(practice.state, pick.answer));
    await _shoot(tester, 'practice_pick_selected');
    await _check(tester);
    await _run(tester, 700);
    await _shoot(tester, 'practice_pick_right');
  });

  testWidgets('pick the meaning, a wrong pick in English', (tester) async {
    final practice = await _open(tester);
    final pick = await practice.reach<PickMeaning>(where: (q) => q.phrase.id == 'hello.kamak-naha');
    await tester.pumpWidget(practiceScreen(practice.cubit, language: 'en', motion: true));
    await _run(tester, 800);
    await _tap(tester, option(practice.state, _wrong(pick)));
    await _check(tester);
    await _run(tester, 700);
    await _shoot(tester, 'practice_pick_wrong_en');
  });

  testWidgets('pick the meaning in Tamil at text scale 2', (tester) async {
    final practice = await _open(tester);
    await practice.reach<PickMeaning>(where: (q) => q.phrase.id == 'hello.kohomada');
    await tester.pumpWidget(practiceScreen(practice.cubit, textScale: 2));
    await tester.pump();
    await _shoot(tester, 'practice_pick_x2');
  });

  testWidgets('build the sentence: started, half built, then a wrong order', (tester) async {
    // The first seed whose build question is the long sentence.
    late Practice practice;
    for (var seed = 1; ; seed++) {
      practice = await _open(tester, lesson: 'about-me', seed: seed);
      if (practice.state.exercises.whereType<BuildSentence>().any((q) => q.words.length >= 5)) break;
    }
    final build = await practice.reach<BuildSentence>();
    await tester.pumpWidget(practiceScreen(practice.cubit, motion: true));
    await _run(tester, 800);
    await _shoot(tester, 'practice_build_start');
    final order = rightTiles(build);
    final half = order.length ~/ 2 + 1;
    for (final tile in order.take(half)) {
      await _tap(tester, bankTile(practice.state, tile));
    }
    await _shoot(tester, 'practice_build_half');
    for (final tile in order.skip(half).toList().reversed) {
      await _tap(tester, bankTile(practice.state, tile));
    }
    await _check(tester);
    await _run(tester, 700);
    await _shoot(tester, 'practice_build_wrong');
  });

  testWidgets('build the sentence right, in English', (tester) async {
    final practice = await _open(tester);
    final build = await practice.reach<BuildSentence>();
    await tester.pumpWidget(practiceScreen(practice.cubit, language: 'en', motion: true));
    await _run(tester, 800);
    for (final tile in rightTiles(build)) {
      await _tap(tester, bankTile(practice.state, tile));
    }
    await _check(tester);
    await _run(tester, 700);
    await _shoot(tester, 'practice_build_right_en');
  });

  testWidgets('build the sentence in Tamil at text scale 2', (tester) async {
    final practice = await _open(tester, lesson: 'about-me');
    final build = await practice.reach<BuildSentence>();
    await tester.pumpWidget(practiceScreen(practice.cubit, textScale: 2));
    await tester.pump();
    for (final tile in rightTiles(build).take(2)) {
      await _tap(tester, bankTile(practice.state, tile));
    }
    await _shoot(tester, 'practice_build_x2_bank');
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
    await tester.pump();
    await _shoot(tester, 'practice_build_x2');
  });

  testWidgets('pick the reply, then a wrong pick', (tester) async {
    final practice = await _open(tester);
    final reply = await practice.reach<PickReply>();
    await tester.pumpWidget(practiceScreen(practice.cubit, motion: true));
    await _run(tester, 800);
    await _shoot(tester, 'practice_reply');
    await _tap(tester, option(practice.state, _wrong(reply)));
    await _check(tester);
    await _run(tester, 700);
    await _shoot(tester, 'practice_reply_wrong');
  });

  for (final language in ['ta', 'en']) {
    testWidgets('say the phrase in $language: first time, listening, a miss, then right', (tester) async {
      final speech = FakeSpeechCheck(allow: false, hold: true);
      final practice = await _open(tester, speech: speech);
      final say = await practice.reach<SayPhrase>();
      speech.hearings.addAll([
        const Heard(['\u0d86\u0dba\u0dd4\u0db6\u0ddd\u0dc0\u0db1\u0dca \u0d9a\u0ddc\u0dc4\u0ddc\u0db8\u0daf']),
        Heard([say.phrase.si]),
      ]);
      await tester.pumpWidget(practiceScreen(practice.cubit, language: language, motion: true));
      await _run(tester, 800);
      await _shoot(tester, 'practice_say_before_$language');
      await _tap(tester, find.byKey(const ValueKey('mic')));
      await _run(tester, 500);
      await _shoot(tester, 'practice_say_listening_$language');
      speech.finish();
      await _run(tester, 400);
      await _shoot(tester, 'practice_say_again_$language');
      await _tap(tester, find.byKey(const ValueKey('mic')));
      speech.finish();
      await _run(tester, 1200);
      await _shoot(tester, 'practice_say_right_$language');
    });
  }

  testWidgets('say the phrase in Tamil at text scale 2, after the last miss', (tester) async {
    final speech = FakeSpeechCheck(
      hearings: [
        for (var i = 0; i < 3; i++) const Heard(['x']),
      ],
    );
    final practice = await _open(tester, speech: speech);
    await practice.reach<SayPhrase>();
    await tester.pumpWidget(practiceScreen(practice.cubit, textScale: 2));
    await tester.pump();
    await _shoot(tester, 'practice_say_x2');
    for (var i = 0; i < 3; i++) {
      await practice.cubit.speak();
    }
    await tester.pump();
    await _shoot(tester, 'practice_say_missed_x2');
  });
}
