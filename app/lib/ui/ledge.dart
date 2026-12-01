import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

import 'package:kiyo/app/motion.dart';
import 'package:kiyo/app/theme.dart';

/// A raised surface: a face sitting on a darker ledge [depth] pixels deep.
/// With [onTap], pressing sinks the face onto the ledge and letting go
/// springs it back slightly past rest (the press motion); with reduced
/// motion the face simply goes down and comes back up.
///
/// The face defaults to the page's white surface on its sand ledge.
class Ledge extends StatefulWidget {
  const Ledge({
    super.key,
    required this.child,
    this.face,
    this.edge,
    this.border,
    this.borderWidth = 2,
    this.depth = 5,
    this.radius = KiyoShape.radius,
    this.circle = false,
    this.gloss = false,
    this.shadow = true,
    this.onTap,
  });

  final Widget child;
  final Color? face;
  final Color? edge;
  final Color? border;
  final double borderWidth;
  final double depth;
  final double radius;
  final bool circle;

  /// A soft band of light across the top of saturated faces.
  final bool gloss;
  final bool shadow;
  final VoidCallback? onTap;

  @override
  State<Ledge> createState() => _LedgeState();
}

class _LedgeState extends State<Ledge> with SingleTickerProviderStateMixin {
  // 0 at rest, 1 pressed down; the spring takes it a little below 0.
  late final AnimationController _press = AnimationController.unbounded(vsync: this);
  bool _held = false;

  bool get _still => MediaQuery.disableAnimationsOf(context);

  void _down() {
    _held = true;
    if (_still) {
      _press.value = 1;
      return;
    }
    // A quick tap still shows the whole press: the spring waits for the face to land.
    _press.animateTo(1, duration: Motion.pressDown, curve: Motion.pressDownCurve).then((_) {
      if (!_held) _release();
    });
  }

  void _up() {
    _held = false;
    if (_still) {
      _press.value = 0;
      return;
    }
    if (!_press.isAnimating) _release();
  }

  void _release() => _press.animateWith(SpringSimulation(Motion.pressSpring, _press.value, 0, 0));

  @override
  void didUpdateWidget(Ledge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.onTap == null && oldWidget.onTap != null) {
      _held = false;
      _press.value = 0;
    }
  }

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = KiyoColors.of(context);
    final w = widget;
    final enabled = w.onTap != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => _down() : null,
      onTapUp: enabled ? (_) => _up() : null,
      onTapCancel: enabled ? _up : null,
      onTap: w.onTap,
      child: CustomPaint(
        painter: _LedgePainter(
          press: _press,
          face: w.face ?? c.surface,
          edge: w.edge ?? c.ledge,
          border: w.border,
          borderWidth: w.borderWidth,
          depth: w.depth,
          radius: w.radius,
          circle: w.circle,
          gloss: w.gloss,
          shadow: w.shadow ? c.shadow : null,
        ),
        child: Padding(
          padding: EdgeInsets.only(bottom: w.depth),
          child: AnimatedBuilder(
            animation: _press,
            builder: (context, child) =>
                Transform.translate(offset: Offset(0, w.depth * _sink(_press.value)), child: child),
            child: w.child,
          ),
        ),
      ),
    );
  }
}

// The face may rise at most this far above rest (a share of the depth) as it springs back.
double _sink(double press) => press.clamp(-0.35, 1.0);

class _LedgePainter extends CustomPainter {
  _LedgePainter({
    required this.press,
    required this.face,
    required this.edge,
    required this.border,
    required this.borderWidth,
    required this.depth,
    required this.radius,
    required this.circle,
    required this.gloss,
    required this.shadow,
  }) : super(repaint: press);

  final Animation<double> press;
  final Color face;
  final Color edge;
  final Color? border;
  final double borderWidth;
  final double depth;
  final double radius;
  final bool circle;
  final bool gloss;
  final Color? shadow;

  static const _glossColor = Color(0x2EFFFFFF);

  RRect _shape(Rect rect) => RRect.fromRectAndRadius(rect, Radius.circular(circle ? rect.shortestSide / 2 : radius));

  @override
  void paint(Canvas canvas, Size size) {
    final p = _sink(press.value);
    final down = p.clamp(0.0, 1.0);
    final height = size.height - depth;
    final ledge = _shape(Rect.fromLTWH(0, depth, size.width, height));
    final top = _shape(Rect.fromLTWH(0, depth * p, size.width, height));
    if (shadow case final shadow?) {
      // Pressed down, the shadow tightens and fades: the face is closer to the page.
      final blur = 14 - 6 * down;
      canvas.drawRRect(
        ledge.shift(Offset(0, 7 - 4 * down)),
        Paint()
          ..color = shadow.withValues(alpha: shadow.a * (1 - 0.6 * down))
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, Shadow.convertRadiusToSigma(blur)),
      );
    }
    canvas.drawRRect(ledge, Paint()..color = edge);
    canvas.drawRRect(top, Paint()..color = face);
    if (border case final border?) {
      canvas.drawRRect(
        top.deflate(borderWidth / 2),
        Paint()
          ..color = border
          ..style = PaintingStyle.stroke
          ..strokeWidth = borderWidth,
      );
    }
    if (gloss) _paintGloss(canvas, top.outerRect);
  }

  void _paintGloss(Canvas canvas, Rect face) {
    final paint = Paint()..color = _glossColor;
    if (circle) {
      // A crescent of light on the upper left.
      final r = face.shortestSide / 2;
      final c = face.center;
      final outer = Path()..addOval(Rect.fromCircle(center: c, radius: r * 0.8));
      final inner = Path()..addOval(Rect.fromCircle(center: c.translate(r * 0.12, r * 0.16), radius: r * 0.8));
      canvas.drawPath(Path.combine(PathOperation.difference, outer, inner), paint);
      return;
    }
    // A band across the top, kept clear of the corners.
    final h = face.height.clamp(0.0, 72.0);
    final inset = h * 0.16;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(face.left + inset * 1.4, face.top + inset * 0.7, face.width - inset * 2.8, h * 0.2),
        Radius.circular(h * 0.1),
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(_LedgePainter old) =>
      old.press != press ||
      old.face != face ||
      old.edge != edge ||
      old.border != border ||
      old.borderWidth != borderWidth ||
      old.depth != depth ||
      old.radius != radius ||
      old.circle != circle ||
      old.gloss != gloss ||
      old.shadow != shadow;
}
