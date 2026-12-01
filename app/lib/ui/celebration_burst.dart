import 'package:flutter/widgets.dart';

import 'package:kiyo/app/theme.dart';
import 'package:kiyo/art/character_style.dart';
import 'package:kiyo/art/particles.dart';
import 'package:kiyo/art/rig.dart';

/// Confetti and sparkles from the character engine's burst, for a lesson
/// done or a reward, in the theme's colours. It fills its box, fires from
/// [origin] when it first appears and again each time [cue] changes, and
/// never takes a tap. With reduced motion it draws nothing.
class CelebrationBurst extends StatefulWidget {
  const CelebrationBurst({
    super.key,
    this.cue = 0,
    this.seed = 1,
    this.origin = const Alignment(0, 0.3),
    this.spread,
    this.delay = Duration.zero,
  });

  final int cue;

  /// Seeds the pieces, so each burst looks random but renders the same.
  final int seed;

  /// Where the pieces leave from, within the box.
  final Alignment origin;

  /// How wide the burst flies, in logical pixels; the box's width when null.
  final double? spread;
  final Duration delay;

  @override
  State<CelebrationBurst> createState() => _CelebrationBurstState();
}

// The engine bursts from a character's chest and rings the head with
// sparkles; this stand-in body puts that chest at the burst's origin.
const _body = Rig(
  base: Offset(200, 466),
  neck: Offset(200, 284),
  shoulderLeft: Offset(128, 334),
  shoulderRight: Offset(272, 334),
  eyeLine: 204,
  browLeft: Offset(160, 168),
  browRight: Offset(240, 168),
  mouth: Offset(200, 252),
  chest: Offset(200, 330),
  headCenter: Offset(200, 190),
  shadow: Size(236, 24),
);

class _CelebrationBurstState extends State<CelebrationBurst> with SingleTickerProviderStateMixin {
  // Seconds since the burst fired; negative while it waits for its delay.
  late final AnimationController _time = AnimationController.unbounded(vsync: this);
  Burst? _burst;
  bool _shown = false;
  bool _still = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.disableAnimationsOf(context);
    if (_still) {
      _time.stop();
      _burst = null;
    } else if (!_shown) {
      _fire();
    }
    _shown = true;
  }

  @override
  void didUpdateWidget(CelebrationBurst oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.cue != oldWidget.cue && !_still) _fire();
  }

  // Called just before a build, so it needs no setState.
  void _fire() {
    final c = KiyoColors.of(context);
    final burst = Burst(
      seed: widget.seed * 7919 + widget.cue,
      rig: _body,
      style: CharacterStyle(
        shadow: c.shadow,
        confetti: [c.teal.color, c.mango.color, c.coral.color, c.teal.pale, c.mango.pale, c.coral.pale],
        sparkles: [c.mango.color, c.teal.color, c.mango.color, c.coral.color],
      ),
    );
    final wait = widget.delay.inMicroseconds / Duration.microsecondsPerSecond;
    _burst = burst;
    _time.value = -wait;
    _time
        .animateTo(
          burst.duration,
          duration: widget.delay + Duration(microseconds: (burst.duration * Duration.microsecondsPerSecond).round()),
        )
        .whenCompleteOrCancel(() {
          if (mounted && _time.value >= burst.duration) setState(() => _burst = null);
        });
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final burst = _burst;
    if (burst == null) return const SizedBox.expand();
    return IgnorePointer(
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: CustomPaint(
            size: Size.infinite,
            painter: _Painter(burst: burst, time: _time, origin: widget.origin, spread: widget.spread),
          ),
        ),
      ),
    );
  }
}

class _Painter extends CustomPainter {
  _Painter({required this.burst, required this.time, required this.origin, required this.spread})
    : super(repaint: time);

  final Burst burst;
  final Animation<double> time;
  final Alignment origin;
  final double? spread;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = (spread ?? size.width) / Stage.size.width;
    final at = origin.alongSize(size);
    final chest = Stage.artOrigin + _body.chest;
    canvas.save();
    canvas.translate(at.dx - chest.dx * scale, at.dy - chest.dy * scale);
    canvas.scale(scale);
    // No character stands between the layers here, so both draw together.
    burst.paint(canvas, time.value, front: false);
    burst.paint(canvas, time.value, front: true);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Painter old) =>
      old.burst != burst || old.time != time || old.origin != origin || old.spread != spread;
}
