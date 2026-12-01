import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/app/theme.dart';

import 'ui_harness.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  for (final (name, theme) in [('light', KiyoTheme.light()), ('dark', KiyoTheme.dark())]) {
    group(name, () {
      test('every text style is Nunito, then the Tamil and Sinhala faces', () {
        final text = theme.textTheme;
        for (final style in [
          text.displayLarge,
          text.headlineMedium,
          text.titleLarge,
          text.titleMedium,
          text.bodyLarge,
          text.bodyMedium,
          text.labelLarge,
        ]) {
          expect(style!.fontFamily, 'Nunito');
          expect(style.fontFamilyFallback, ['NotoSansTamil', 'NotoSansSinhala']);
        }
      });

      test('carries the kit colours, and the page is the scaffold', () {
        final colors = theme.extension<KiyoColors>()!;
        expect(theme.scaffoldBackgroundColor, colors.page);
        expect(theme.colorScheme.primary, colors.teal.face);
        expect(theme.colorScheme.secondary, colors.coral.face);
        expect(theme.colorScheme.tertiary, colors.mango.color);
      });

      test('labels stay readable', () {
        final colors = theme.extension<KiyoColors>()!;
        // White labels on the deeper faces are large and heavy, so 3:1 is the bar.
        expect(_contrast(Colors.white, colors.teal.face), greaterThanOrEqualTo(3));
        expect(_contrast(Colors.white, colors.coral.face), greaterThanOrEqualTo(3));
        expect(_contrast(colors.ink, colors.page), greaterThanOrEqualTo(7));
        expect(_contrast(colors.inkSoft, colors.page), greaterThanOrEqualTo(4.5));
        expect(_contrast(colors.teal.ink, colors.teal.tint), greaterThanOrEqualTo(4.5));
        expect(_contrast(colors.coral.ink, colors.coral.tint), greaterThanOrEqualTo(4.5));
      });
    });
  }

  testWidgets('the Tamil locale keeps the type scale', (tester) async {
    late TextTheme text;
    await showKit(
      tester,
      Builder(
        builder: (context) {
          text = Theme.of(context).textTheme;
          return const SizedBox();
        },
      ),
    );
    expect(text.titleLarge!.fontSize, 21);
    expect(text.titleLarge!.height, 1.32);
    expect(text.bodyLarge!.fontSize, 17);
  });

  test('colours blend between light and dark', () {
    final half = KiyoColors.light.lerp(KiyoColors.dark, 0.5);
    expect(half.page, Color.lerp(KiyoColors.light.page, KiyoColors.dark.page, 0.5));
    expect(half.teal.face, KiyoColors.light.teal.face);
    expect(KiyoColors.light.copyWith(ink: Colors.black).ink, Colors.black);
  });
}
