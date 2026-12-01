import 'package:flutter/widgets.dart';

import 'package:kiyo/app/theme.dart';
import 'package:kiyo/ui/glyphs.dart';

/// A round badge with a tick (right) or a cross (wrong) in a white ring.
/// [drawn] draws the mark on, from 0 to 1.
class MarkBadge extends StatelessWidget {
  const MarkBadge({super.key, required this.right, required this.size, this.drawn = 1});

  final bool right;
  final double size;
  final double drawn;

  @override
  Widget build(BuildContext context) {
    final c = KiyoColors.of(context);
    final tone = right ? c.teal : c.coral;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: tone.face,
        shape: BoxShape.circle,
        border: Border.all(color: c.surface, width: size * 0.09),
        boxShadow: [BoxShadow(color: c.shadow, blurRadius: 8, offset: const Offset(0, 3))],
      ),
      child: CustomPaint(
        painter: right
            ? CheckPainter(color: const Color(0xFFFFFFFF), drawn: drawn)
            : CrossPainter(color: const Color(0xFFFFFFFF), drawn: drawn),
      ),
    );
  }
}
