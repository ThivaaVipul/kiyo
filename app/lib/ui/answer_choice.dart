import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:kiyo/app/motion.dart';
import 'package:kiyo/app/theme.dart';
import 'package:kiyo/ui/glyphs.dart';
import 'package:kiyo/ui/ledge.dart';
import 'package:kiyo/ui/mark_badge.dart';
import 'package:kiyo/ui/motion_clock.dart';
import 'package:kiyo/ui/whole_word_text.dart';

enum AnswerState { idle, selected, right, wrong }

/// One answer to pick. Moving to [AnswerState.right] plays the right motion
/// (tint, pop, a tick drawn in, sparkles); moving to [AnswerState.wrong]
/// plays the wrong one (a soft tint and a short shake). Built straight into
/// a state, or with reduced motion, it shows that state still.
class AnswerChoice extends StatefulWidget {
  const AnswerChoice({
    super.key,
    required this.label,
    this.state = AnswerState.idle,
    this.onTap,
    this.celebrate = true,
  });

  final String label;
  final AnswerState state;

  /// Null once the question is answered.
  final VoidCallback? onTap;

  /// False to reveal the right answer after a wrong pick calmly: the tint
  /// and the tick, without the pop and sparkles that reward a right pick.
  final bool celebrate;

  static const depth = 5.0;
  static const minHeight = 64.0;
  static const badgeSize = 30.0;

  @override
  State<AnswerChoice> createState() => _AnswerChoiceState();
}

class _AnswerChoiceState extends State<AnswerChoice> with SingleTickerProviderStateMixin {
  late final MotionClock _clock = MotionClock(vsync: this, length: Motion.answerTotal);
  late AnswerState _from = widget.state;

  @override
  void didUpdateWidget(AnswerChoice oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.state == oldWidget.state) return;
    _from = oldWidget.state;
    if (MediaQuery.disableAnimationsOf(context)) {
      _clock.settle();
    } else {
      _clock.start();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) _clock.settle();
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = KiyoColors.of(context);
    final text = Theme.of(context).textTheme.titleMedium!.copyWith(fontSize: 19);
    return Semantics(
      button: widget.onTap != null,
      selected: widget.state == AnswerState.selected,
      child: AnimatedBuilder(animation: _clock.listenable, builder: (context, _) => _frame(c, text, _clock.elapsed)),
    );
  }

  Widget _frame(KiyoColors c, TextStyle text, Duration t) {
    final state = widget.state;
    final right = state == AnswerState.right;
    final wrong = state == AnswerState.wrong;
    final tint = wrong
        ? Motion.wrongTintCurve.transform(beat(t, Duration.zero, Motion.wrongTint))
        : Motion.rightTintCurve.transform(beat(t, Duration.zero, Motion.rightTint));
    final look = _Look.lerp(_Look.of(_from, c), _Look.of(state, c), tint);
    final party = right && widget.celebrate;
    final scale = party ? _pop(beat(t, Duration.zero, Motion.rightPop)) : 1.0;
    final shift = wrong ? _shake(beat(t, Duration.zero, Motion.wrongShake)) : 0.0;

    Widget? badge;
    if (right) {
      final u = beat(t, Motion.rightTickDelay, Motion.rightTick);
      badge = _Badge(
        right: true,
        grow: party ? Motion.rightTickCurve.transform(u) : tint,
        turn: party ? -0.6 * (1 - u) : 0,
        drawn: Motion.rightTickDrawCurve.transform(beat(t, Motion.rightTickDrawAt, Motion.rightTickDraw)),
        sparkles: party ? beat(t, Motion.rightSparkleDelay, Motion.rightSparkle) : 0,
        colors: [c.mango.color, c.teal.color, c.mango.color, c.coral.color, c.mango.color],
      );
    } else if (wrong) {
      badge = _Badge(right: false, grow: tint, turn: 0, drawn: tint, sparkles: 0, colors: const []);
    }

    return Transform.translate(
      offset: Offset(shift, 0),
      child: Transform.scale(
        scale: scale,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Ledge(
              face: look.face,
              edge: look.edge,
              border: look.border,
              borderWidth: 2.5,
              depth: AnswerChoice.depth,
              onTap: widget.onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: AnswerChoice.minHeight, minWidth: double.infinity),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  child: Center(
                    heightFactor: 1,
                    child: WholeWordText(widget.label, style: text.copyWith(color: look.ink)),
                  ),
                ),
              ),
            ),
            if (badge != null) PositionedDirectional(end: -8, top: -10, child: badge),
          ],
        ),
      ),
    );
  }

  // A damped boing: up past full size, a little under, settled exactly at the end.
  static double _pop(double u) => 1 + 0.09 * math.sin(3 * math.pi * u) * (1 - u) * (1 - u);

  // Two and a half side-to-side swings that die away, in pixels.
  static double _shake(double u) => 8 * math.sin(5 * math.pi * u) * (1 - u);
}

/// The colours of one answer state.
class _Look {
  const _Look(this.face, this.edge, this.border, this.ink);

  final Color face;
  final Color edge;
  final Color border;
  final Color ink;

  static _Look of(AnswerState state, KiyoColors c) => switch (state) {
    AnswerState.idle => _Look(c.surface, c.ledge, c.line, c.ink),
    AnswerState.selected => _Look(c.surface, c.teal.color, c.teal.color, c.teal.ink),
    AnswerState.right => _Look(c.teal.tint, c.teal.color, c.teal.color, c.teal.ink),
    AnswerState.wrong => _Look(c.coral.tint, c.coral.color, c.coral.color, c.coral.ink),
  };

  static _Look lerp(_Look a, _Look b, double t) => _Look(
    Color.lerp(a.face, b.face, t)!,
    Color.lerp(a.edge, b.edge, t)!,
    Color.lerp(a.border, b.border, t)!,
    Color.lerp(a.ink, b.ink, t)!,
  );
}

/// The corner badge, with the sparkles that fly off it.
class _Badge extends StatelessWidget {
  const _Badge({
    required this.right,
    required this.grow,
    required this.turn,
    required this.drawn,
    required this.sparkles,
    required this.colors,
  });

  final bool right;
  final double grow;
  final double turn;
  final double drawn;
  final double sparkles;
  final List<Color> colors;

  // Up and out, away from the answer's text.
  static const _angles = [-2.6, -1.75, -0.95, -0.2, 0.55];

  @override
  Widget build(BuildContext context) {
    const size = AnswerChoice.badgeSize;
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        foregroundPainter: SparklesPainter(
          progress: sparkles,
          colors: colors,
          angles: _angles,
          inner: size * 0.7,
          travel: size * 0.85,
        ),
        child: Transform.rotate(
          angle: turn,
          child: Transform.scale(
            scale: grow,
            child: MarkBadge(right: right, size: size, drawn: drawn),
          ),
        ),
      ),
    );
  }
}
