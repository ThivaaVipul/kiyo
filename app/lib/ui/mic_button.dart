import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:kiyo/app/motion.dart';
import 'package:kiyo/app/theme.dart';
import 'package:kiyo/ui/ledge.dart';

/// Speak and check's microphone: a large round button on its ledge. While [listening] it turns coral with a stop
/// mark, and a ring around it breathes and swells with the voice's [level] (0 to 1); with reduced motion the ring
/// holds still. Without [onPressed] it lies greyed.
class MicButton extends StatefulWidget {
  const MicButton({
    super.key,
    required this.listening,
    required this.level,
    required this.label,
    this.onPressed,
    this.size = 92,
  });

  final bool listening;
  final ValueListenable<double> level;
  final String label;
  final VoidCallback? onPressed;
  final double size;

  /// How far past the button the ring reaches at full voice.
  static const reach = 24.0;
  static const depth = 7.0;

  @override
  State<MicButton> createState() => _MicButtonState();
}

class _MicButtonState extends State<MicButton> with SingleTickerProviderStateMixin {
  late final AnimationController _breath = AnimationController(vsync: this, duration: Motion.listenBreath);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(MicButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    final moving = widget.listening && !MediaQuery.disableAnimationsOf(context);
    if (moving && !_breath.isAnimating) unawaited(_breath.repeat());
    if (!moving && _breath.isAnimating) _breath.reset();
  }

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = KiyoColors.of(context);
    final w = widget;
    final enabled = w.onPressed != null;
    final tone = w.listening ? c.coral : c.teal;
    final still = MediaQuery.disableAnimationsOf(context);
    final side = w.size + 2 * MicButton.reach;
    final button = Semantics(
      button: true,
      enabled: enabled,
      label: w.label,
      excludeSemantics: true,
      child: SizedBox(
        width: w.size,
        child: Ledge(
          face: enabled ? tone.face : c.sunken,
          edge: enabled ? tone.edge : c.ledge,
          depth: MicButton.depth,
          circle: true,
          gloss: enabled,
          shadow: enabled,
          onTap: w.onPressed,
          child: SizedBox.square(
            dimension: w.size,
            child: Icon(
              w.listening ? Icons.stop_rounded : Icons.mic_rounded,
              size: w.size * 0.5,
              color: enabled ? Colors.white : c.muted,
            ),
          ),
        ),
      ),
    );
    return SizedBox(
      width: side,
      height: side,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (w.listening)
            ValueListenableBuilder<double>(
              valueListenable: w.level,
              builder: (context, level, _) => TweenAnimationBuilder<double>(
                tween: Tween(end: still ? 0.4 : level),
                duration: still ? Duration.zero : Motion.listenFollow,
                curve: Motion.listenCurve,
                builder: (context, swell, _) => AnimatedBuilder(
                  animation: _breath,
                  builder: (context, _) => CustomPaint(
                    size: Size.square(side),
                    painter: _Ring(
                      // In and out once a breath.
                      radius:
                          w.size / 2 +
                          6 +
                          3 * (1 - math.cos(_breath.value * 2 * math.pi)) / 2 +
                          (MicButton.reach - 9) * swell,
                      color: tone.color.withValues(alpha: 0.22),
                    ),
                  ),
                ),
              ),
            ),
          button,
        ],
      ),
    );
  }
}

/// The ring, centred on the button's face, which sits half the ledge's depth above the middle.
class _Ring extends CustomPainter {
  const _Ring({required this.radius, required this.color});

  final double radius;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) =>
      canvas.drawCircle(size.center(const Offset(0, -MicButton.depth / 2)), radius, Paint()..color = color);

  @override
  bool shouldRepaint(_Ring oldDelegate) => oldDelegate.radius != radius || oldDelegate.color != color;
}
