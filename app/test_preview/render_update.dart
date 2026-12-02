// Renders the update banner's states on Home for checking by eye, into test_preview/out/update/: a new version on
// offer, downloading, failed and back from the installer, each in Tamil, English and Tamil at double text, plus the
// download in the dark and in Settings. Not part of the test suite. From app/:
//   flutter test test_preview/render_update.dart
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/l10n/app_localizations.dart';

import '../test/app/app_harness.dart';
import '../test/support/fakes.dart';
import '../test/ui/ui_harness.dart' show loadFonts;

const _out = 'test_preview/out/update';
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

/// Plays [time] on a 30 fps clock, so the cast settles into a pose worth a still.
Future<void> _play(WidgetTester tester, Duration time) async {
  for (var t = Duration.zero; t < time; t += _frame) {
    await tester.pump(_frame);
  }
}

enum _Shown { ready, downloading, failed, downloaded }

void main() {
  setUpAll(loadFonts);

  Future<void> banner(
    WidgetTester tester,
    _Shown shown, {
    String language = 'ta',
    double textScale = 1,
    bool dark = false,
    String at = '/',
  }) async {
    phoneView(tester, textScale: textScale);
    final screens = Screens(
      store: FakeSettingsStore(language: language, dailyGoal: 2),
      updates: FakeUpdateSource(release: releaseOf('0.4.1')),
      updatesOn: true,
    );
    await tester.pumpWidget(screens.build(dark: dark, at: at));
    await _play(tester, const Duration(milliseconds: 600));
    final update = find.text(lookupAppLocalizations(Locale(language)).updateAction);
    switch (shown) {
      case _Shown.ready:
        break;
      case _Shown.downloading:
        screens.downloads
          ..steps = [45]
          ..hold = Completer<void>();
      case _Shown.failed:
        screens.downloads.error = const SocketException('connection reset');
      case _Shown.downloaded:
        break;
    }
    if (shown != _Shown.ready) await tester.tap(update);
    // Kavya's greeting is over by then: how Home looks most of the time.
    await _play(tester, const Duration(milliseconds: 1800));
    final suffix = '$language${textScale == 1 ? '' : '_x2'}${dark ? '_dark' : ''}';
    await _shoot(tester, screens, '${at == '/' ? 'home' : 'settings'}_${shown.name}_$suffix');
  }

  for (final shown in _Shown.values) {
    testWidgets('${shown.name} ta', (tester) => banner(tester, shown));
    testWidgets('${shown.name} en', (tester) => banner(tester, shown, language: 'en'));
    testWidgets('${shown.name} ta x2', (tester) => banner(tester, shown, textScale: 2));
  }
  testWidgets('downloading dark', (tester) => banner(tester, _Shown.downloading, dark: true));
  testWidgets('downloading in Settings', (tester) => banner(tester, _Shown.downloading, at: '/settings'));
}
