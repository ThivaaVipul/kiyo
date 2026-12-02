import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:kiyo/app/theme.dart';
import 'package:kiyo/l10n/app_localizations.dart';
import 'package:kiyo/ui/ledge.dart';
import 'package:kiyo/ui/streak_flame.dart';

/// Today, at a glance: the streak and the daily goal ring, before Settings. Without [day] (still loading) only the
/// name and Settings show.
class HomeBar extends StatelessWidget implements PreferredSizeWidget {
  const HomeBar({super.key, this.day});

  final ({int streak, int today, int goal})? day;

  static const height = 72.0;

  // Short counts and a name: past this the bar would crowd the path for no gain in reading.
  static const _maxTextScale = 1.5;

  @override
  Size get preferredSize => const Size.fromHeight(height);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = KiyoColors.of(context);
    final text = Theme.of(context).textTheme;
    final day = this.day;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: _maxTextScale,
      child: AppBar(
        toolbarHeight: height,
        titleSpacing: KiyoShape.gutter,
        title: Text(l10n.appTitle, style: text.headlineLarge!.copyWith(color: c.teal.ink, letterSpacing: -0.5)),
        actions: [
          if (day != null) ...[
            _Chip(
              tip: l10n.homeStreak(day.streak),
              padding: const EdgeInsetsDirectional.fromSTEB(12, 7, 16, 7),
              child: StreakFlame(
                count: day.streak,
                lit: day.today > 0,
                size: 26,
                style: text.titleLarge!.copyWith(
                  fontSize: 20,
                  height: 1.2,
                  color: day.today > 0 ? c.coral.ink : c.inkSoft,
                ),
              ),
            ),
            const SizedBox(width: 10),
            _Chip(
              tip: l10n.homeGoal(day.today, day.goal),
              padding: const EdgeInsets.all(5),
              child: GoalRing(
                value: day.goal > 0 ? day.today / day.goal : 0,
                child: Icon(
                  day.today >= day.goal ? Icons.check_rounded : Icons.flag_rounded,
                  size: 17,
                  color: c.mango.ink,
                ),
              ),
            ),
            const SizedBox(width: 4),
          ],
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: l10n.settingsTitle,
            onPressed: () => context.go('/settings'),
          ),
          const SizedBox(width: KiyoShape.gutter - 12),
        ],
      ),
    );
  }
}

/// A small raised chip that says what it means when tapped.
class _Chip extends StatefulWidget {
  const _Chip({required this.tip, required this.padding, required this.child});

  final String tip;
  final EdgeInsetsGeometry padding;
  final Widget child;

  @override
  State<_Chip> createState() => _ChipState();
}

class _ChipState extends State<_Chip> {
  final _tooltip = GlobalKey<TooltipState>();

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      key: _tooltip,
      message: widget.tip,
      triggerMode: TooltipTriggerMode.manual,
      child: Ledge(
        depth: 4,
        radius: KiyoShape.radiusSmall,
        onTap: () => _tooltip.currentState?.ensureTooltipVisible(),
        child: Padding(padding: widget.padding, child: widget.child),
      ),
    );
  }
}

/// Today's goal as a thick ring, filling with each session.
class GoalRing extends StatelessWidget {
  const GoalRing({super.key, required this.value, this.size = 32, this.stroke = 5, this.child});

  /// Sessions done over the goal; full at 1.
  final double value;
  final double size;
  final double stroke;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final c = KiyoColors.of(context);
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _RingPainter(value: value.clamp(0.0, 1.0), stroke: stroke, track: c.mango.tint, fill: c.mango.color),
        child: Center(child: child),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.value, required this.stroke, required this.track, required this.fill});

  final double value;
  final double stroke;
  final Color track;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, 2 * math.pi, false, paint..color = track);
    if (value > 0) canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * value, false, paint..color = fill);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.value != value || old.stroke != stroke || old.track != track || old.fill != fill;
}
