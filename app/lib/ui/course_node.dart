import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import 'package:kiyo/app/motion.dart';
import 'package:kiyo/app/theme.dart';
import 'package:kiyo/ui/glyphs.dart';
import 'package:kiyo/ui/ledge.dart';
import 'package:kiyo/ui/motion_clock.dart';

enum CourseNodeState { done, current, locked }

/// A lesson on the course path: a round button on a ledge. Done is teal with
/// a tick, current is larger, coral, with a play sign (or a letter set's
/// [letter]) and a glow, locked is sand with a padlock. Going from locked to
/// open plays the unlock motion: the shackle pops, the lock flies off, the
/// node crouches, jumps into its new colour and lands on a spring.
class CourseNode extends StatefulWidget {
  const CourseNode({super.key, required this.state, this.onTap, this.semanticLabel, this.letter, this.size = 72});

  final CourseNodeState state;
  final VoidCallback? onTap;
  final String? semanticLabel;

  /// A letter set's first letter, drawn in place of the play sign.
  final String? letter;

  /// The face of a done or locked node; the current one is [grow] times larger.
  final double size;

  static const grow = 1.28;
  static const depth = 7.0;
  static const currentDepth = 8.0;

  /// The space every node takes, whatever its state, so a path never shifts.
  static Size boxFor(double size) => Size(size * grow, size * grow + currentDepth);

  @override
  State<CourseNode> createState() => _CourseNodeState();
}

class _CourseNodeState extends State<CourseNode> with SingleTickerProviderStateMixin {
  late final MotionClock _clock = MotionClock(vsync: this, length: Motion.unlockTotal);
  late CourseNodeState _from = widget.state;
  bool _unlocking = false;

  // How far the node jumps, in pixels, and how hard it lands.
  static const _jump = 16.0;
  static final _landing = SpringSimulation(Motion.unlockLandingSpring, 0, 0, -4);

  @override
  void didUpdateWidget(CourseNode oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.state == oldWidget.state) return;
    _from = oldWidget.state;
    _unlocking = _from == CourseNodeState.locked;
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
    return Semantics(
      button: widget.onTap != null,
      label: widget.semanticLabel,
      excludeSemantics: true,
      child: SizedBox.fromSize(
        size: CourseNode.boxFor(widget.size),
        child: AnimatedBuilder(
          animation: _clock.listenable,
          builder: (context, _) => _unlocking ? _unlock(c, _clock.elapsed) : _blend(c, _clock.elapsed),
        ),
      ),
    );
  }

  // Any change but an unlock cross-fades.
  Widget _blend(KiyoColors c, Duration t) {
    final k = Motion.blendCurve.transform(beat(t, Duration.zero, Motion.blend));
    final look = _Look.lerp(_Look.of(_from, c, widget.size), _Look.of(widget.state, c, widget.size), k);
    return _node(c, look, glyph: _glyph(c, widget.state, k));
  }

  Widget _unlock(KiyoColors c, Duration t) {
    final jumpAt = Motion.unlockCrouchAt + Motion.unlockCrouch;
    final landAt = jumpAt + Motion.unlockJump;
    final j = beat(t, jumpAt, Motion.unlockJump);

    // Crouch, stretch up through the jump, then squash on landing and spring back.
    double squash;
    if (t < jumpAt) {
      squash = -0.1 * Motion.unlockCrouchCurve.transform(beat(t, Motion.unlockCrouchAt, Motion.unlockCrouch));
    } else if (t < landAt) {
      // Out of the crouch into a stretch, round again by touchdown.
      squash = 0.05 * math.sin(math.pi * j) - 0.1 * (1 - Curves.easeOut.transform(math.min(1, j * 3)));
    } else {
      squash = _landing.x(seconds(t - landAt));
    }
    final lift = t > jumpAt && t < landAt ? _jump * 4 * j * (1 - j) : 0.0;

    final from = _Look.of(CourseNodeState.locked, c, widget.size);
    final to = _Look.of(widget.state, c, widget.size);
    final tint = Motion.unlockTintCurve.transform(beat(t, jumpAt, Motion.unlockTint));
    final look = _Look.lerp(from, to, tint).copyWith(
      face: lerpDouble(from.faceSize, to.faceSize, Motion.unlockGrowCurve.transform(j)),
      glow: to.glow * Motion.unlockGlowCurve.transform(beat(t, landAt, Motion.unlockGlow)),
    );
    final icon = Motion.unlockIconCurve.transform(beat(t, Motion.unlockIconAt, Motion.unlockIcon));

    final out = beat(t, Motion.unlockLockOutAt, Motion.unlockLockOut);
    final fly = Motion.unlockLockOutCurve.transform(out);
    final shackle = beat(t, Duration.zero, Motion.unlockShackle);
    // The lock wobbles as it opens, then flies up clear of the node and only
    // then fades, so it never lingers over the new face.
    final lock = out >= 1
        ? null
        : Transform.translate(
            offset: Offset(0, -widget.size * 1.05 * fly - CourseNode.depth / 2),
            child: Transform.rotate(
              angle: 0.16 * math.sin(2 * math.pi * shackle) * (1 - shackle) + 0.4 * fly,
              child: Opacity(
                opacity: 1 - out * out * out,
                child: SizedBox.square(
                  dimension: widget.size * 0.42 * (1 - 0.3 * out),
                  child: CustomPaint(
                    painter: LockPainter(
                      color: c.muted,
                      hole: from.faceColor,
                      open: Motion.unlockShackleCurve.transform(shackle),
                    ),
                  ),
                ),
              ),
            ),
          );

    return _node(
      c,
      look,
      glyph: _glyph(c, widget.state, icon, scale: icon),
      lift: lift,
      squash: squash,
      sparkles: beat(t, landAt, Motion.unlockSparkle),
      overlay: lock,
    );
  }

  Widget _glyph(KiyoColors c, CourseNodeState state, double k, {double scale = 1}) {
    final letter = widget.letter;
    if (state == CourseNodeState.current && letter != null) {
      return FractionallySizedBox(
        widthFactor: 0.62,
        heightFactor: 0.62,
        child: Transform.scale(
          scale: scale,
          // Fitted to the face, so the letter keeps its size at any text scale.
          child: FittedBox(
            child: Text(
              letter,
              key: const ValueKey('node-letter'),
              style: TextStyle(
                fontFamily: 'NotoSansSinhala',
                fontFamilyFallback: const ['Nunito'],
                fontSize: widget.size * 0.5,
                fontWeight: FontWeight.w700,
                height: 1.2,
                leadingDistribution: TextLeadingDistribution.even,
                color: Colors.white.withValues(alpha: k.clamp(0.0, 1.0)),
              ),
            ),
          ),
        ),
      );
    }
    final painter = switch (state) {
      CourseNodeState.done => CheckPainter(color: Colors.white, drawn: k),
      CourseNodeState.current => PlayPainter(color: Colors.white.withValues(alpha: k.clamp(0.0, 1.0))),
      CourseNodeState.locked => LockPainter(
        color: c.muted.withValues(alpha: k.clamp(0.0, 1.0)),
        hole: c.sunken,
      ),
    };
    final share = state == CourseNodeState.locked ? 0.42 : 0.6;
    return FractionallySizedBox(
      widthFactor: share,
      heightFactor: share,
      child: Transform.scale(
        scale: scale,
        child: CustomPaint(painter: painter),
      ),
    );
  }

  Widget _node(
    KiyoColors c,
    _Look look, {
    Widget? glyph,
    double lift = 0,
    double squash = 0,
    double sparkles = 0,
    Widget? overlay,
  }) {
    final face = look.faceSize;
    // The face's centre sits half a ledge above the box's centre.
    final center = Offset(0, -look.depth / 2);
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        if (look.glow > 0)
          Transform.translate(
            offset: center,
            child: _Glow(color: c.coral.face, size: face, glow: look.glow),
          ),
        Transform.translate(
          offset: Offset(0, -lift),
          child: Transform(
            alignment: Alignment.bottomCenter,
            transform: Matrix4.diagonal3Values(1 - 0.6 * squash, 1 + squash, 1),
            child: SizedBox(
              width: face,
              height: face + look.depth,
              child: Ledge(
                face: look.faceColor,
                edge: look.edgeColor,
                depth: look.depth,
                circle: true,
                gloss: look.gloss,
                shadow: look.shadow,
                onTap: widget.onTap,
                child: SizedBox.square(
                  dimension: face,
                  child: Center(child: glyph),
                ),
              ),
            ),
          ),
        ),
        if (sparkles > 0 && sparkles < 1)
          Transform.translate(
            offset: center,
            child: IgnorePointer(
              child: CustomPaint(
                size: Size.square(face),
                painter: SparklesPainter(
                  progress: sparkles,
                  colors: [c.mango.color, c.coral.color, c.mango.color, c.teal.color, c.mango.color],
                  angles: const [-2.7, -1.95, -1.2, -0.45, 0.35],
                  inner: face * 0.62,
                  travel: face * 0.3,
                  star: face * 0.11,
                ),
              ),
            ),
          ),
        ?overlay,
      ],
    );
  }
}

/// Two soft rings around the current lesson, inviting a tap.
class _Glow extends StatelessWidget {
  const _Glow({required this.color, required this.size, required this.glow});

  final Color color;
  final double size;
  final double glow;

  @override
  Widget build(BuildContext context) {
    final grow = 0.7 + 0.3 * glow;
    return IgnorePointer(
      child: CustomPaint(
        size: Size.square(size),
        painter: _GlowPainter(color: color, radius: size / 2 * grow, glow: glow),
      ),
    );
  }
}

class _GlowPainter extends CustomPainter {
  _GlowPainter({required this.color, required this.radius, required this.glow});

  final Color color;
  final double radius;
  final double glow;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    canvas.drawCircle(c, radius * 1.48, Paint()..color = color.withValues(alpha: 0.12 * glow));
    canvas.drawCircle(
      c,
      radius * 1.24,
      Paint()
        ..color = color.withValues(alpha: 0.4 * glow)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(_GlowPainter old) => old.color != color || old.radius != radius || old.glow != glow;
}

/// How a node looks in one state.
class _Look {
  const _Look({
    required this.faceColor,
    required this.edgeColor,
    required this.faceSize,
    required this.depth,
    required this.gloss,
    required this.shadow,
    required this.glow,
  });

  final Color faceColor;
  final Color edgeColor;
  final double faceSize;
  final double depth;
  final bool gloss;
  final bool shadow;
  final double glow;

  static _Look of(CourseNodeState state, KiyoColors c, double size) => switch (state) {
    CourseNodeState.done => _Look(
      faceColor: c.teal.face,
      edgeColor: c.teal.edge,
      faceSize: size,
      depth: CourseNode.depth,
      gloss: true,
      shadow: true,
      glow: 0,
    ),
    CourseNodeState.current => _Look(
      faceColor: c.coral.face,
      edgeColor: c.coral.edge,
      faceSize: size * CourseNode.grow,
      depth: CourseNode.currentDepth,
      gloss: true,
      shadow: true,
      glow: 1,
    ),
    CourseNodeState.locked => _Look(
      faceColor: c.sunken,
      edgeColor: c.ledge,
      faceSize: size,
      depth: CourseNode.depth,
      gloss: false,
      shadow: false,
      glow: 0,
    ),
  };

  static _Look lerp(_Look a, _Look b, double t) => _Look(
    faceColor: Color.lerp(a.faceColor, b.faceColor, t)!,
    edgeColor: Color.lerp(a.edgeColor, b.edgeColor, t)!,
    faceSize: lerpDouble(a.faceSize, b.faceSize, t)!,
    depth: lerpDouble(a.depth, b.depth, t)!,
    gloss: t < 0.5 ? a.gloss : b.gloss,
    shadow: t < 0.5 ? a.shadow : b.shadow,
    glow: lerpDouble(a.glow, b.glow, t)!,
  );

  _Look copyWith({double? face, double? glow}) => _Look(
    faceColor: faceColor,
    edgeColor: edgeColor,
    faceSize: face ?? faceSize,
    depth: depth,
    gloss: gloss,
    shadow: shadow,
    glow: glow ?? this.glow,
  );
}
