// Renders Home, the welcome and Settings for checking by eye, into test_preview/out/home/: Home fresh and
// mid-course with a review due (Tamil, English, double text, dark), the two welcome steps, and Settings. Not part of
// the test suite. From app/:
//   flutter test test_preview/render_home.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/l10n/app_localizations.dart';

import '../test/app/app_harness.dart';
import '../test/support/core_fakes.dart';
import '../test/support/fakes.dart';
import '../test/ui/ui_harness.dart' show loadFonts;

const _out = 'test_preview/out/home';
const _ratio = 2.0;
const _frame = Duration(microseconds: 33333);

Future<void> _shoot(WidgetTester tester, Screens screens, String name) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(screens.key));
  final image = (await tester.runAsync(() => boundary.toImage(pixelRatio: _ratio)))!;
  await tester.runAsync(() async {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('$_out/$name.png')..parent.createSync(recursive: true);
    await file.writeAsBytes(data!.buffer.asUint8List());
  });
  image.dispose();
}

/// Plays [time] on a 30 fps clock, so the cast reaches a pose worth a still.
Future<void> _play(WidgetTester tester, Duration time) async {
  for (var t = Duration.zero; t < time; t += _frame) {
    await tester.pump(_frame);
  }
}

/// Three days in a row, lesson 1 done two days ago (its 9 phrases now due), one session of two today.
Future<FakeProgressStore> _midCourse() async {
  final progress = FakeProgressStore();
  final now = DateTime.now();
  final twoDaysAgo = now.subtract(const Duration(days: 2));
  await progress.completeLesson('hello', [for (var i = 0; i < 9; i++) 'hello.p$i'], twoDaysAgo);
  for (final day in [twoDaysAgo, now.subtract(const Duration(days: 1)), now]) {
    await progress.recordSession(day);
  }
  return progress;
}

void main() {
  setUpAll(loadFonts);

  Future<void> home(
    WidgetTester tester,
    String name, {
    bool mid = true,
    String language = 'ta',
    double textScale = 1,
    bool dark = false,
    // Kavya's greeting is over by then: how Home looks most of the time.
    Duration at = const Duration(milliseconds: 2400),
  }) async {
    phoneView(tester, textScale: textScale);
    final screens = Screens(
      store: FakeSettingsStore(language: language, dailyGoal: 2),
      progress: mid ? await _midCourse() : FakeProgressStore(),
    );
    await tester.pumpWidget(screens.build(dark: dark));
    await _play(tester, at);
    await _shoot(tester, screens, name);
  }

  testWidgets('home fresh', (tester) => home(tester, 'home_fresh_ta', mid: false));
  testWidgets('home mid', (tester) => home(tester, 'home_mid_ta'));
  testWidgets('home greeting', (tester) => home(tester, 'home_mid_ta_greet', at: const Duration(milliseconds: 900)));
  testWidgets('home mid en', (tester) => home(tester, 'home_mid_en', language: 'en'));
  testWidgets('home mid large', (tester) => home(tester, 'home_mid_ta_x2', textScale: 2));
  testWidgets('home mid dark', (tester) => home(tester, 'home_mid_ta_dark', dark: true));

  Future<void> welcome(WidgetTester tester, String name, {bool reminder = false, double textScale = 1}) async {
    phoneView(tester, textScale: textScale);
    final screens = Screens(store: FakeSettingsStore(welcomed: false));
    await tester.pumpWidget(screens.build(at: '/welcome'));
    await _play(tester, const Duration(milliseconds: 900));
    if (reminder) {
      final tamil = find.text(lookupAppLocalizations(const Locale('ta')).languageTamil);
      await tester.ensureVisible(tamil);
      await tester.tap(tamil);
      await _play(tester, const Duration(milliseconds: 900));
    }
    await _shoot(tester, screens, name);
  }

  testWidgets('welcome hello', (tester) => welcome(tester, 'welcome_hello_ta'));
  testWidgets('welcome reminder', (tester) => welcome(tester, 'welcome_reminder_ta', reminder: true));
  testWidgets('welcome hello large', (tester) => welcome(tester, 'welcome_hello_ta_x2', textScale: 2));
  testWidgets(
    'welcome reminder large',
    (tester) => welcome(tester, 'welcome_reminder_ta_x2', reminder: true, textScale: 2),
  );

  Future<void> settings(WidgetTester tester, String name, {double textScale = 1}) async {
    phoneView(tester, textScale: textScale);
    final screens = Screens(store: FakeSettingsStore(reminder: 8 * 60, dailyGoal: 2));
    await tester.pumpWidget(screens.build(at: '/settings'));
    await _play(tester, const Duration(milliseconds: 600));
    await _shoot(tester, screens, name);
  }

  testWidgets('settings', (tester) => settings(tester, 'settings_ta'));
  testWidgets('settings large', (tester) => settings(tester, 'settings_ta_x2', textScale: 2));
}
