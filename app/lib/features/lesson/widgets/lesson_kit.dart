import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:kiyo/app/motion.dart';
import 'package:kiyo/app/theme.dart';
import 'package:kiyo/core/content/content.dart' show Phrase;
import 'package:kiyo/l10n/app_localizations.dart';
import 'package:kiyo/ui/kiyo_button.dart';
import 'package:kiyo/ui/ledge.dart';
import 'package:kiyo/ui/lesson_progress_bar.dart';
import 'package:kiyo/ui/whole_word_text.dart';

/// Back to wherever the session was opened from, or Home.
void leaveSession(BuildContext context) {
  final router = GoRouter.maybeOf(context);
  if (router == null) {
    unawaited(Navigator.maybePop(context));
  } else if (router.canPop()) {
    router.pop();
  } else {
    router.go('/');
  }
}

/// Sinhala in its own face, so joined letters shape within one font.
TextStyle sinhalaStyle(KiyoColors c, double size) => TextStyle(
  fontFamily: 'NotoSansSinhala',
  fontFamilyFallback: const ['Nunito'],
  fontSize: size,
  fontWeight: FontWeight.w600,
  height: 1.3,
  color: c.ink,
);

/// Tamil letters in the Tamil face, which also has the small voiced 3.
TextStyle tamilStyle(KiyoColors c, double size, {Color? color, FontWeight weight = FontWeight.w700}) => TextStyle(
  fontFamily: 'NotoSansTamil',
  fontFamilyFallback: const ['Nunito', 'NotoSansSinhala'],
  fontSize: size,
  fontWeight: weight,
  height: 1.35,
  color: color ?? c.ink,
);

/// The helper line in the app's language: Tamil letters, or English letters.
String lettersOf(Phrase phrase, String language) => language == 'en' ? phrase.lettersEn : phrase.lettersTa;

/// The small a that marks the "ae" sounds in Tamil letters. No bundled face has it, so it is drawn
/// as Nunito's raised a, which looks the same everywhere.
final _aeMark = String.fromCharCode(0x1D43);
final _raisedA = String.fromCharCode(0xAA);

/// [letters] ready for a plain text label in the theme's faces: the "ae" mark drawn as a raised a.
String plainLetters(String letters) => letters.replaceAll(_aeMark, _raisedA);

/// The four lines of a phrase: the Sinhala (largest, smaller for long phrases), the same words in Tamil
/// letters and in English letters, and the meaning in the app's language.
class PhraseLines extends StatelessWidget {
  const PhraseLines({super.key, required this.phrase});

  final Phrase phrase;

  static double sinhalaSize(String si) => si.length <= 10
      ? 46
      : si.length <= 18
      ? 40
      : 34;

  @override
  Widget build(BuildContext context) {
    final c = KiyoColors.of(context);
    final text = Theme.of(context).textTheme;
    final language = Localizations.localeOf(context).languageCode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WholeWordText(phrase.si, style: sinhalaStyle(c, sinhalaSize(phrase.si)), textAlign: TextAlign.start),
        const SizedBox(height: 2),
        HelperLetters(phrase.lettersTa, style: tamilStyle(c, 22), markColor: c.inkSoft),
        const SizedBox(height: 2),
        WholeWordText(
          phrase.lettersEn,
          style: text.titleMedium!.copyWith(fontSize: 19, fontWeight: FontWeight.w700, color: c.inkSoft, height: 1.3),
          textAlign: TextAlign.start,
        ),
        const SizedBox(height: 14),
        const Dashes(),
        const SizedBox(height: 12),
        WholeWordText(
          phrase.meaning.of(language),
          style: text.titleMedium!.copyWith(fontSize: 19, fontWeight: FontWeight.w800, color: c.teal.ink, height: 1.35),
          textAlign: TextAlign.start,
        ),
      ],
    );
  }
}

/// Tamil helper letters with their marks (the small 3 of a voiced sound, the small a of the "ae"
/// sounds) set smaller and softer, so the word stays the thing to read. Like [WholeWordText], it
/// wraps only between words and shrinks a word too wide for the line instead of splitting it.
class HelperLetters extends StatelessWidget {
  const HelperLetters(
    this.text, {
    super.key,
    required this.style,
    required this.markColor,
    this.textAlign = TextAlign.start,
    this.minScale = 0.65,
  });

  final String text;
  final TextStyle style;
  final Color markColor;
  final TextAlign textAlign;
  final double minScale;

  static final _space = RegExp(r'\s+');

  static bool isMark(int rune) =>
      rune == 0xB2 ||
      rune == 0xB3 ||
      rune == 0xB9 ||
      (rune >= 0x2070 && rune <= 0x209F) ||
      (rune >= 0x1D2C && rune <= 0x1D6A);

  TextSpan _span(String text, TextStyle base) {
    final children = <TextSpan>[];
    final run = StringBuffer();
    void flush() {
      if (run.isEmpty) return;
      children.add(TextSpan(text: run.toString()));
      run.clear();
    }

    for (final rune in text.runes) {
      if (!isMark(rune)) {
        run.writeCharCode(rune);
        continue;
      }
      flush();
      final mark = String.fromCharCode(rune);
      final ae = mark == _aeMark;
      children.add(
        TextSpan(
          text: ae ? _raisedA : mark,
          semanticsLabel: ae ? mark : null,
          style: TextStyle(
            fontFamily: ae ? 'Nunito' : null,
            fontSize: base.fontSize! * (ae ? 0.9 : 0.8),
            fontWeight: FontWeight.w500,
            color: markColor,
          ),
        ),
      );
    }
    flush();
    return TextSpan(style: base, children: children);
  }

  @override
  Widget build(BuildContext context) {
    final full = DefaultTextStyle.of(context).style.merge(style);
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = _fit(context, full, constraints.maxWidth);
        return Text.rich(_span(text, full.copyWith(fontSize: full.fontSize! * scale)), textAlign: textAlign);
      },
    );
  }

  double _fit(BuildContext context, TextStyle full, double width) {
    if (!width.isFinite) return 1;
    final scaler = MediaQuery.textScalerOf(context);
    final size = full.fontSize!;
    final floor = math.min(1.0, minScale * size / scaler.scale(size));
    final painter = TextPainter(textDirection: Directionality.of(context), textScaler: scaler, maxLines: 1);
    try {
      var scale = 1.0;
      for (var pass = 0; pass < 3; pass++) {
        final sized = full.copyWith(fontSize: size * scale);
        var widest = 0.0;
        for (final word in text.split(_space)) {
          if (word.isEmpty) continue;
          painter.text = _span(word, sized);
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

/// The dashed rule between a phrase's letters and its meaning.
class Dashes extends StatelessWidget {
  const Dashes({super.key});

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 3,
    width: double.infinity,
    child: CustomPaint(painter: _DashPainter(KiyoColors.of(context).line)),
  );
}

class _DashPainter extends CustomPainter {
  const _DashPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (var x = 1.5; x < size.width; x += 12) {
      canvas.drawLine(Offset(x, 1.5), Offset(math.min(x + 4, size.width - 1.5), 1.5), paint);
    }
  }

  @override
  bool shouldRepaint(_DashPainter oldDelegate) => oldDelegate.color != color;
}

/// A round sound button on its ledge: the teal play button, or the white slow one.
class SoundButton extends StatelessWidget {
  const SoundButton({super.key, required this.label, required this.onPressed, this.slow = false, this.size = 56});

  final String label;
  final VoidCallback? onPressed;
  final bool slow;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = KiyoColors.of(context);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: SizedBox(
        width: size,
        child: Ledge(
          face: slow ? c.surface : c.teal.face,
          edge: slow ? c.ledge : c.teal.edge,
          border: slow ? c.line : null,
          depth: size >= 80 ? 7 : 5,
          circle: true,
          gloss: !slow,
          onTap: onPressed,
          child: SizedBox.square(
            dimension: size,
            child: Icon(
              slow ? Icons.slow_motion_video_rounded : Icons.volume_up_rounded,
              size: size * (slow ? 0.5 : 0.52),
              color: slow ? c.teal.ink : Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

/// A white card on its ledge, with a tail rising toward whoever speaks: [tail] is the tip's distance
/// from the left edge; null for no tail.
class Bubble extends StatelessWidget {
  const Bubble({super.key, required this.child, this.tail, this.padding = const EdgeInsets.fromLTRB(20, 16, 16, 18)});

  final Widget child;
  final double? tail;
  final EdgeInsets padding;

  static const _tail = Size(42, 26);

  @override
  Widget build(BuildContext context) {
    final card = Ledge(
      depth: 5,
      radius: KiyoShape.radiusLarge,
      border: KiyoColors.of(context).line,
      child: Padding(padding: padding, child: child),
    );
    final tail = this.tail;
    if (tail == null) return card;
    return LayoutBuilder(
      builder: (context, constraints) {
        // The tail's foot stays on the straight part of the top edge.
        final inset = KiyoShape.radiusLarge + _tail.width / 2;
        final x = tail.clamp(inset, math.max(inset, constraints.maxWidth - inset));
        return Stack(
          clipBehavior: Clip.none,
          children: [
            card,
            Positioned(
              left: x - _tail.width / 2,
              top: 2 - _tail.height,
              child: const BubbleTail(size: _tail),
            ),
          ],
        );
      },
    );
  }
}

/// A speech bubble's tail, its tip up.
class BubbleTail extends StatelessWidget {
  const BubbleTail({super.key, this.size = const Size(34, 22)});

  final Size size;

  @override
  Widget build(BuildContext context) {
    final c = KiyoColors.of(context);
    return CustomPaint(
      size: size,
      painter: _TailPainter(fill: c.surface, stroke: c.line),
    );
  }
}

class _TailPainter extends CustomPainter {
  const _TailPainter({required this.fill, required this.stroke});

  final Color fill;
  final Color stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(0, h)
      ..quadraticBezierTo(w * 0.42, h * 0.55, w * 0.56, 0)
      ..quadraticBezierTo(w * 0.64, h * 0.6, w, h)
      ..close();
    canvas.drawPath(path, Paint()..color = fill);
    canvas.drawPath(
      path,
      Paint()
        ..color = stroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round,
    );
    // Opens the join, so the tail and the card read as one shape.
    canvas.drawRect(Rect.fromLTWH(1.4, h - 1.2, w - 2.8, 4), Paint()..color = fill);
  }

  @override
  bool shouldRepaint(_TailPainter oldDelegate) => oldDelegate.fill != fill || oldDelegate.stroke != stroke;
}

/// The main button at the foot of a stage, clear of the system bar. With [onBack], a round Back button
/// sits to its left, as tall as it.
class FootButton extends StatelessWidget {
  const FootButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.onBack,
    this.tone = KiyoButtonTone.teal,
  });

  final String label;
  final VoidCallback? onPressed;
  final VoidCallback? onBack;
  final KiyoButtonTone tone;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final onBack = this.onBack;
    Widget back = const SizedBox.shrink();
    if (onBack != null) {
      back = Padding(
        padding: const EdgeInsetsDirectional.only(end: 12),
        child: _BackButton(size: _faceHeight(context), onPressed: onBack),
      );
      if (!still) {
        back = TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: Motion.blend,
          curve: Motion.blendCurve,
          builder: (context, shown, child) => Opacity(opacity: shown, child: child),
          child: back,
        );
      }
    }
    return Padding(
      padding: EdgeInsets.fromLTRB(KiyoShape.gutter, 10, KiyoShape.gutter, 20 + MediaQuery.paddingOf(context).bottom),
      child: Row(
        children: [
          // Continue makes room as Back comes in, instead of jumping aside. A still screen just
          // shows it: a size animation of no length re-lays itself out mid-layout.
          if (still)
            back
          else
            AnimatedSize(
              duration: Motion.blend,
              curve: Motion.blendCurve,
              alignment: AlignmentDirectional.centerStart,
              clipBehavior: Clip.none,
              child: back,
            ),
          Expanded(
            child: KiyoButton(label: label, tone: tone, onPressed: onPressed),
          ),
        ],
      ),
    );
  }

  /// The height of Continue's face, its label's line and padding as KiyoButton sets them, so Back
  /// matches it at any text size.
  double _faceHeight(BuildContext context) {
    final style = Theme.of(context).textTheme.titleLarge!.copyWith(fontSize: 20, fontWeight: FontWeight.w800);
    final painter = TextPainter(
      text: TextSpan(text: label, style: DefaultTextStyle.of(context).style.merge(style)),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final height = painter.height;
    painter.dispose();
    return math.max(KiyoButton.minHeight, height + 24);
  }
}

/// The round Back button: a plain face on its ledge, like the kit's quiet buttons.
class _BackButton extends StatelessWidget {
  const _BackButton({required this.size, required this.onPressed});

  final double size;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = KiyoColors.of(context);
    final label = AppLocalizations.of(context).lessonBack;
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: SizedBox(
          key: const ValueKey('back'),
          width: size,
          child: Ledge(
            face: c.surface,
            edge: c.ledge,
            border: c.line,
            depth: KiyoButton.depth,
            circle: true,
            onTap: onPressed,
            child: SizedBox.square(
              dimension: size,
              child: Icon(Icons.arrow_back_rounded, size: size * 0.46, color: c.teal.ink),
            ),
          ),
        ),
      ),
    );
  }
}

/// The bar over a session's stages: close, and the session's progress.
class SessionTopBar extends StatelessWidget {
  const SessionTopBar({super.key, required this.progress});

  /// From 0 to 1.
  final double progress;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(6, 8, KiyoShape.gutter, 6),
    child: Row(
      children: [
        IconButton(
          key: const ValueKey('close'),
          icon: const Icon(Icons.close_rounded, size: 30),
          color: KiyoColors.of(context).inkSoft,
          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
          onPressed: () => leaveSession(context),
        ),
        const SizedBox(width: 6),
        Expanded(child: LessonProgressBar(value: progress)),
      ],
    ),
  );
}
