import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:kiyo/app/motion.dart';
import 'package:kiyo/app/theme.dart';
import 'package:kiyo/ui/glyphs.dart';
import 'package:kiyo/ui/kiyo_button.dart';
import 'package:kiyo/ui/mark_badge.dart';
import 'package:kiyo/ui/motion_clock.dart';
import 'package:kiyo/ui/whole_word_text.dart';

/// The verdict after an answer, for the bottom of the screen: a badge, a
/// [title], an optional [line] (say, the phrase and its meaning) and a
/// continue button. It rises [delay] after it appears. Right: teal, the badge
/// pops with a tick and sparkles. Wrong: a soft coral tint and a short shake.
class FeedbackPanel extends StatefulWidget {
  const FeedbackPanel({
    super.key,
    required this.right,
    required this.title,
    this.line,
    required this.continueLabel,
    required this.onContinue,
    this.delay = Motion.panelDelay,
  });

  final bool right;
  final String title;
  final String? line;
  final String continueLabel;
  final VoidCallback onContinue;
  final Duration delay;

  static const badgeSize = 48.0;

  @override
  State<FeedbackPanel> createState() => _FeedbackPanelState();
}

class _FeedbackPanelState extends State<FeedbackPanel> with SingleTickerProviderStateMixin {
  late final MotionClock _clock = MotionClock(vsync: this, length: _length);
  bool _started = false;

  Duration get _length {
    final badge = widget.delay + Motion.panelBadgeDelay;
    final ends = [
      widget.delay + Motion.panelRise,
      badge + Motion.panelBadge,
      badge + Motion.rightSparkleDelay - Motion.rightTickDelay + Motion.rightSparkle,
      badge + Motion.wrongShake,
    ];
    return ends.reduce((a, b) => a > b ? a : b);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _clock.settle();
    } else if (!_started) {
      _clock.start();
    }
    _started = true;
  }

  @override
  void didUpdateWidget(FeedbackPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A new verdict in the same place plays again.
    if (widget.right != oldWidget.right && !MediaQuery.disableAnimationsOf(context)) _clock.start();
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = KiyoColors.of(context);
    final tone = widget.right ? c.teal : c.coral;
    final text = Theme.of(context).textTheme;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final content = Padding(
      padding: EdgeInsets.fromLTRB(KiyoShape.gutter, 22, KiyoShape.gutter, 24 + bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AnimatedBuilder(
            animation: _clock.listenable,
            builder: (context, _) => _header(c, tone, text, _clock.elapsed),
          ),
          const SizedBox(height: 18),
          KiyoButton(
            label: widget.continueLabel,
            tone: widget.right ? KiyoButtonTone.teal : KiyoButtonTone.coral,
            onPressed: widget.onContinue,
          ),
        ],
      ),
    );
    return AnimatedBuilder(
      animation: _clock.listenable,
      child: content,
      builder: (context, child) {
        final u = beat(_clock.elapsed, widget.delay, Motion.panelRise);
        final rise = Motion.panelRiseCurve.transform(u);
        return IgnorePointer(
          // A second tap meant for the answer must not land on continue.
          ignoring: u < 1,
          child: FractionalTranslation(
            translation: Offset(0, 1 - rise),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // The wash reaches below the panel, so the overshoot never shows a gap.
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  bottom: -64,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: tone.tint,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(KiyoShape.radiusLarge + 4)),
                    ),
                  ),
                ),
                child!,
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _header(KiyoColors c, KiyoTone tone, TextTheme text, Duration t) {
    final start = widget.delay + Motion.panelBadgeDelay;
    final u = beat(t, start, Motion.panelBadge);
    final right = widget.right;
    final grow = right ? Motion.rightTickCurve.transform(u) : Motion.wrongTintCurve.transform(u);
    // The mark draws itself as late after the badge as an answer's tick does.
    final drawn = Motion.rightTickDrawCurve.transform(
      beat(t, start + Motion.rightTickDrawAt - Motion.rightTickDelay, Motion.rightTickDraw),
    );
    final s = beat(t, start, Motion.wrongShake);
    // Two and a half swings that die away, in pixels.
    final shake = right ? 0.0 : 7 * math.sin(5 * math.pi * s) * (1 - s);
    final titleStyle = text.headlineSmall!.copyWith(fontSize: 26, color: tone.ink);
    final lineStyle = text.bodyLarge!.copyWith(fontWeight: FontWeight.w700, color: tone.ink);
    const size = FeedbackPanel.badgeSize;
    return Semantics(
      liveRegion: true,
      child: Transform.translate(
        offset: Offset(shake, 0),
        child: Row(
          children: [
            SizedBox.square(
              dimension: size,
              child: CustomPaint(
                foregroundPainter: SparklesPainter(
                  progress: right
                      ? beat(t, start + Motion.rightSparkleDelay - Motion.rightTickDelay, Motion.rightSparkle)
                      : 0,
                  colors: [c.mango.color, c.teal.color, c.mango.color, c.coral.color, c.mango.color, c.teal.color],
                  angles: const [-2.4, -1.6, -0.8, 0, 0.8, 2.6],
                  inner: size * 0.62,
                  travel: size * 0.55,
                  star: 9,
                ),
                child: Transform.rotate(
                  angle: right ? -0.5 * (1 - u) : 0,
                  child: Transform.scale(
                    scale: grow,
                    child: MarkBadge(right: right, size: size, drawn: drawn),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Transform.scale(
                    alignment: AlignmentDirectional.centerStart,
                    scale: right ? 0.6 + 0.4 * grow : 1,
                    child: WholeWordText(widget.title, style: titleStyle, textAlign: TextAlign.start),
                  ),
                  if (widget.line case final line?) ...[
                    const SizedBox(height: 2),
                    WholeWordText(line, style: lineStyle, textAlign: TextAlign.start),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
