import 'dart:convert';
import 'dart:ui' show BoxHeightStyle;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/app/theme.dart';
import 'package:kiyo/l10n/app_localizations.dart';

import '../support/art_harness.dart';

/// A small phone, 360 logical pixels wide: the tightest width the kit must fit.
const smallPhone = Size(360, 760);

/// Shows [child] on a Kiyo page sized like [size]; see [onPage].
Future<void> showKit(
  WidgetTester tester,
  Widget child, {
  Size size = smallPhone,
  double textScale = 1,
  bool still = false,
  bool dark = false,
  EdgeInsets padding = const EdgeInsets.all(20),
  Alignment alignment = Alignment.center,
}) async {
  usePhone(tester, size);
  await tester.pumpWidget(
    onPage(child, textScale: textScale, still: still, dark: dark, padding: padding, alignment: alignment),
  );
}

/// How many lines the paragraph [text] finds is laid out on.
int lineCount(WidgetTester tester, Finder text) {
  final paragraph = tester.renderObject<RenderParagraph>(text);
  final length = paragraph.text.toPlainText().length;
  // Full-height boxes, so runs in different fonts on one line share a top.
  final boxes = paragraph.getBoxesForSelection(
    TextSelection(baseOffset: 0, extentOffset: length),
    boxHeightStyle: BoxHeightStyle.max,
  );
  return {for (final box in boxes) box.top.round()}.length;
}

/// How many words [text] has, so no more lines than that means no word was split.
int wordCount(String text) => text.trim().split(RegExp(r'\s+')).length;

/// Loads every font in the app's font manifest (Nunito, the Noto faces and
/// Material Icons), so text lays out and renders as it does on a phone, not
/// in the test font's boxes.
Future<void> loadFonts() async {
  final manifest = jsonDecode(await rootBundle.loadString('FontManifest.json')) as List<dynamic>;
  for (final family in manifest.cast<Map<String, dynamic>>()) {
    final loader = FontLoader(family['family'] as String);
    for (final font in (family['fonts'] as List<dynamic>).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }
}

/// [child] on a Kiyo page, in Tamil unless [locale] says otherwise. The
/// page is wrapped in [captureKey]'s boundary for key frames.
Widget onPage(
  Widget child, {
  Locale locale = const Locale('ta'),
  double textScale = 1,
  bool still = false,
  bool dark = false,
  EdgeInsets padding = const EdgeInsets.all(24),
  Alignment alignment = Alignment.center,
}) {
  return RepaintBoundary(
    key: captureKey,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: dark ? KiyoTheme.dark() : KiyoTheme.light(),
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      builder: (context, page) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: still, textScaler: TextScaler.linear(textScale)),
        child: page!,
      ),
      home: Scaffold(
        body: Padding(
          padding: padding,
          child: Align(alignment: alignment, child: child),
        ),
      ),
    ),
  );
}

/// Words the tests and renders show, in Tamil (escaped, as code writes it).
abstract final class Ta {
  static const hello = '\u0bb5\u0ba3\u0b95\u0bcd\u0b95\u0bae\u0bcd';
  static const thanks = '\u0ba8\u0ba9\u0bcd\u0bb1\u0bbf';
  static const sorry = '\u0bae\u0ba9\u0bcd\u0ba9\u0bbf\u0b95\u0bcd\u0b95\u0bb5\u0bc1\u0bae\u0bcd';
  static const okay = '\u0baa\u0bb0\u0bb5\u0bbe\u0baf\u0bbf\u0bb2\u0bcd\u0bb2\u0bc8';
  static const howAreYou =
      '\u0b8e\u0baa\u0bcd\u0baa\u0b9f\u0bbf \u0b87\u0bb0\u0bc1\u0b95\u0bcd\u0b95\u0bbf\u0bb1\u0bc0\u0bb0\u0bcd\u0b95\u0bb3\u0bcd?';
  static const continueLabel = '\u0ba4\u0bca\u0b9f\u0bb0\u0bb5\u0bc1\u0bae\u0bcd';
  static const start = '\u0ba4\u0bca\u0b9f\u0b99\u0bcd\u0b95\u0bc1';
  static const right = '\u0b9a\u0bb0\u0bbf!';
  static const wrong = '\u0ba4\u0bb5\u0bb1\u0bc1';
  static const rightAnswer = '\u0b9a\u0bb0\u0bbf\u0baf\u0bbe\u0ba9 \u0baa\u0ba4\u0bbf\u0bb2\u0bcd';
  static const lesson2 = '\u0baa\u0bbe\u0b9f\u0bae\u0bcd 2';
  static const firstWords =
      '\u0bb5\u0ba3\u0b95\u0bcd\u0b95\u0bae\u0bcd, \u0ba8\u0ba9\u0bcd\u0bb1\u0bbf, '
      '\u0bae\u0ba9\u0bcd\u0ba9\u0bbf\u0b95\u0bcd\u0b95\u0bb5\u0bc1\u0bae\u0bcd';
  static const aboutMe = '\u0b8e\u0ba9\u0bcd\u0ba9\u0bc8\u0baa\u0bcd \u0baa\u0bb1\u0bcd\u0bb1\u0bbf';
  static const numbers =
      '\u0b8e\u0ba3\u0bcd\u0b95\u0bb3\u0bcd \u0b92\u0ba9\u0bcd\u0bb1\u0bc1 \u0bae\u0bc1\u0ba4\u0bb2\u0bcd '
      '\u0baa\u0ba4\u0bcd\u0ba4\u0bc1 \u0bb5\u0bb0\u0bc8';
  static const money = '\u0b95\u0bbe\u0b9a\u0bc1\u0bae\u0bcd \u0bb5\u0bbf\u0bb2\u0bc8\u0baf\u0bc1\u0bae\u0bcd';

  /// "n phrases".
  static String phrases(int n) => '$n \u0b9a\u0bca\u0bb1\u0bcd\u0bb1\u0bca\u0b9f\u0bb0\u0bcd\u0b95\u0bb3\u0bcd';

  /// "n days".
  static String days(int n) => '$n \u0ba8\u0bbe\u0bb3\u0bcd';

  /// Sinhala "ayubowan", then its meaning.
  static const helloLine = '\u0d86\u0dba\u0dd4\u0db6\u0ddd\u0dc0\u0db1\u0dca  =  $hello';
}
