import 'package:flutter/material.dart';

/// A plain stand-in theme; colours, type and motion come with the look pass (M3).
abstract final class KiyoTheme {
  static const _seed = Color(0xFF1F8F80);

  // Text in Tamil or Sinhala uses the bundled fonts, so every phone shapes it the same.
  static const _scripts = ['NotoSansTamil', 'NotoSansSinhala'];

  static ThemeData light() => _build(Brightness.light);

  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final base = ThemeData(colorSchemeSeed: _seed, brightness: brightness);
    return base.copyWith(
      textTheme: base.textTheme.apply(fontFamilyFallback: _scripts),
      primaryTextTheme: base.primaryTextTheme.apply(fontFamilyFallback: _scripts),
    );
  }
}
