// Renders the lesson player's key frames for checking by eye into test_preview/out/lesson/: the
// dialogue mid-word, a phrase card, the end mid-celebration, in Tamil and English and at double
// text size. Not part of the test suite. From app/:
//   flutter test test_preview/render_lesson.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/core/content/content.dart';
import 'package:kiyo/core/report/report_mistake.dart';
import 'package:kiyo/features/lesson/cubit/session_cubit.dart';
import 'package:kiyo/features/lesson/lesson_page.dart';

import '../test/features/lesson/lesson_harness.dart';
import '../test/features/lesson/session_helpers.dart';
import '../test/support/art_harness.dart';
import '../test/ui/ui_harness.dart';

const _out = 'test_preview/out/lesson';

/// A tall phone: 412 x 915 logical pixels, written at 2x.
const _phone = Size(412, 915);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AssetContentRepository content;

  setUpAll(() async {
    await loadFonts();
    content = await loadCourse();
  });

  Future<void> save(WidgetTester tester, String name) async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(captureKey));
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: pixelRatio);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      final file = File('$_out/$name.png')..parent.createSync(recursive: true);
      await file.writeAsBytes(data!.buffer.asUint8List());
    });
  }

  /// Opens [lesson] with motion on, steps to [stage] item [index], and plays its clip up to its
  /// widest mouth, as the player would report it at 30 fps.
  Future<SessionDeps> open(
    WidgetTester tester, {
    String lesson = 'hello',
    SessionStage stage = SessionStage.dialogue,
    int index = 0,
    Locale locale = const Locale('ta'),
    double textScale = 1,
    bool dark = false,
  }) async {
    final deps = SessionDeps(
      content: content,
      reporter: MistakeReporter(to: 'reports@example.com', open: (_) async => true),
    );
    await showSession(
      tester,
      deps,
      '/lesson/$lesson',
      (_) => LessonPage(lessonId: lesson),
      locale: locale,
      textScale: textScale,
      still: false,
      dark: dark,
      size: _phone,
    );
    final cubit = sessionOf(tester);
    while (cubit.state.stage != stage ||
        (stage == SessionStage.dialogue ? cubit.state.line : cubit.state.card) != index) {
      await cubit.next();
    }
    // Past the line's fade-in, as the first sound would be on a phone.
    for (var ms = 0; ms < 200; ms += 33) {
      await tester.pump(const Duration(milliseconds: 33));
    }
    final mouth = cubit.state.talk!.clip.mouth;
    final widest = [for (final shape in '3210'.split('')) mouth.indexOf(shape)].firstWhere((at) => at >= 0);
    final until = Duration(microseconds: (widest + 0.5) * Duration.microsecondsPerSecond ~/ 30);
    for (var t = Duration.zero; t < until; t += const Duration(microseconds: 33333)) {
      deps.player.emit(t);
      await tester.pump(const Duration(microseconds: 33333));
    }
    deps.player.emit(until);
    await tester.pump(const Duration(milliseconds: 16));
    return deps;
  }

  /// Runs [lesson] to its end after two days in a row, and stops [at] into the celebration.
  Future<void> finish(
    WidgetTester tester,
    Duration at, {
    Locale locale = const Locale('ta'),
    double textScale = 1,
    bool dark = false,
  }) async {
    final deps = SessionDeps(content: content);
    final today = DateTime.now();
    deps.progress.sessions.addAll([today.subtract(const Duration(days: 2)), today.subtract(const Duration(days: 1))]);
    await showSession(
      tester,
      deps,
      '/lesson/hello',
      (_) => const LessonPage(lessonId: 'hello'),
      locale: locale,
      textScale: textScale,
      still: false,
      dark: dark,
      size: _phone,
    );
    await finishAll(sessionOf(tester));
    await tester.pump();
    for (var t = Duration.zero; t < at; t += const Duration(milliseconds: 33)) {
      await tester.pump(const Duration(milliseconds: 33));
    }
  }

  Future<void> close(WidgetTester tester) => tester.pumpWidget(const SizedBox());

  testWidgets('dialogue: the partner says hello', (tester) async {
    await open(tester, index: 2);
    await save(tester, 'dialogue_talk');
    await close(tester);
  });

  testWidgets('dialogue: the learner says sorry, in English', (tester) async {
    await open(tester, locale: const Locale('en'));
    await save(tester, 'dialogue_en');
    await close(tester);
  });

  testWidgets('dialogue: the shopkeeper at the shop', (tester) async {
    await open(tester, lesson: 'money', index: 1);
    await save(tester, 'dialogue_shop');
    await close(tester);
  });

  testWidgets('a phrase card with its tip and report action', (tester) async {
    await open(tester, stage: SessionStage.cards, index: 1);
    await save(tester, 'card');
    await close(tester);
  });

  testWidgets('a long phrase card, in English', (tester) async {
    await open(tester, lesson: 'about-me', stage: SessionStage.cards, index: 4, locale: const Locale('en'));
    await save(tester, 'card_en');
    await close(tester);
  });

  testWidgets('done, through the celebration to rest', (tester) async {
    await finish(tester, const Duration(milliseconds: 500));
    await save(tester, 'done_0500');
    var ms = 500;
    for (final (until, name) in [(900, 'done'), (1500, 'done_1500'), (3000, 'done_settled')]) {
      for (; ms < until; ms += 33) {
        await tester.pump(const Duration(milliseconds: 33));
      }
      await save(tester, name);
    }
    await close(tester);
  });

  testWidgets('the night theme', (tester) async {
    await open(tester, index: 2, dark: true);
    await save(tester, 'dialogue_dark');
    await close(tester);
    await open(tester, stage: SessionStage.cards, index: 1, dark: true);
    await save(tester, 'card_dark');
    await close(tester);
    await finish(tester, const Duration(seconds: 3), dark: true);
    await save(tester, 'done_dark');
    await close(tester);
  });

  testWidgets('double text size in Tamil', (tester) async {
    await open(tester, lesson: 'about-me', index: 6, textScale: 2);
    await save(tester, 'dialogue_large');
    await close(tester);
    await open(tester, lesson: 'about-me', stage: SessionStage.cards, index: 6, textScale: 2);
    await save(tester, 'card_large');
    await close(tester);
    await finish(tester, const Duration(seconds: 3), textScale: 2);
    await save(tester, 'done_large');
    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -800));
    await tester.pump(const Duration(milliseconds: 500));
    await save(tester, 'done_large_end');
    await close(tester);
  });
}
