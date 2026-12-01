import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Text that wraps only between words. Tamil and Sinhala break badly inside a
/// word, sometimes between a letter and its vowel sign, so when the widest
/// word is wider than the line the whole text shrinks until it fits, rather
/// than Flutter splitting it. It never shrinks below [minScale] of the
/// style's own size, whatever the phone's text scale, so large text stays
/// large wherever it fits.
class WholeWordText extends StatelessWidget {
  const WholeWordText(
    this.text, {
    super.key,
    required this.style,
    this.textAlign = TextAlign.center,
    this.minScale = 0.65,
  });

  final String text;
  final TextStyle style;
  final TextAlign textAlign;
  final double minScale;

  static final _space = RegExp(r'\s+');

  @override
  Widget build(BuildContext context) {
    final full = DefaultTextStyle.of(context).style.merge(style);
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = _fit(context, full, constraints.maxWidth);
        return Text(
          text,
          textAlign: textAlign,
          style: scale == 1 ? style : style.copyWith(fontSize: full.fontSize! * scale),
        );
      },
    );
  }

  double _fit(BuildContext context, TextStyle full, double width) {
    if (!width.isFinite || full.fontSize == null) return 1;
    final scaler = MediaQuery.textScalerOf(context);
    final size = full.fontSize!;
    // The floor is a share of the unscaled size, so at double text it allows half again as much shrinking.
    final floor = math.min(1.0, minScale * size / scaler.scale(size));
    final painter = TextPainter(textDirection: Directionality.of(context), textScaler: scaler, maxLines: 1);
    try {
      var scale = 1.0;
      // Text scaling may not be linear, so measure again after each shrink.
      for (var pass = 0; pass < 3; pass++) {
        final sized = full.copyWith(fontSize: size * scale);
        var widest = 0.0;
        for (final word in text.split(_space)) {
          if (word.isEmpty) continue;
          painter.text = TextSpan(text: word, style: sized);
          painter.layout();
          widest = math.max(widest, painter.width);
        }
        if (widest <= width) return scale;
        scale = math.max(floor, scale * width / widest * 0.99);
        if (scale == floor) return scale;
      }
      return scale;
    } finally {
      painter.dispose();
    }
  }
}
