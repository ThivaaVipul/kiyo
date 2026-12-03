import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:kiyo/app/motion.dart';
import 'package:kiyo/app/theme.dart';
import 'package:kiyo/art/motions.dart';
import 'package:kiyo/art/rig.dart';
import 'package:kiyo/features/lesson/cubit/session_cubit.dart';
import 'package:kiyo/features/lesson/widgets/cast.dart';
import 'package:kiyo/features/lesson/widgets/lesson_kit.dart';
import 'package:kiyo/l10n/app_localizations.dart';
import 'package:kiyo/ui/celebration_burst.dart';
import 'package:kiyo/ui/ledge.dart';
import 'package:kiyo/ui/streak_flame.dart';
import 'package:kiyo/ui/whole_word_text.dart';

/// The session's end: the host cheers in a burst of confetti over soft rays, then what was learned or
/// reviewed and the streak, counting up when this session added a day.
class DoneView extends StatelessWidget {
  const DoneView({super.key, required this.state});

  final SessionState state;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = KiyoColors.of(context);
    final text = Theme.of(context).textTheme;
    final host = state.host;
    final night = Theme.of(context).brightness == Brightness.dark;
    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, room) {
              // The words take about this much; the host gets the rest, up to a size that keeps it a scene.
              final words = 40 + 230 * MediaQuery.textScalerOf(context).scale(1);
              final width = math
                  .min(room.maxWidth * 0.82, (room.maxHeight - words) * Stage.aspectRatio)
                  .clamp(180.0, 340.0);
              final height = width / Stage.aspectRatio;
              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: KiyoShape.gutter),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: room.maxHeight),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        height: height,
                        width: double.infinity,
                        child: Stack(
                          clipBehavior: Clip.none,
                          alignment: Alignment.topCenter,
                          children: [
                            Positioned.fill(
                              child: CustomPaint(
                                painter: _Sunburst(
                                  center: Offset(room.maxWidth / 2 - KiyoShape.gutter, height * 0.56),
                                  // Warmer than the mango wash by day; at night the wash itself, fading out.
                                  ray: night
                                      ? Color.lerp(c.mango.tint, c.page, 0.35)!
                                      : Color.lerp(c.mango.tint, c.mango.pale, 0.3)!,
                                  disc: night ? c.mango.tint : Color.lerp(c.mango.tint, c.mango.pale, 0.16)!,
                                ),
                              ),
                            ),
                            // A second, wider burst: behind the host, so no piece crosses the face.
                            Positioned.fill(
                              child: CelebrationBurst(
                                seed: 4,
                                origin: const Alignment(0, 0.5),
                                spread: width * 1.4,
                                delay: Motion.burstDelay * 2,
                              ),
                            ),
                            if (host != null)
                              SizedBox(
                                width: width,
                                child: CastFigure(id: host, action: CharacterAction.cheer, cue: 1, seed: 9),
                              ),
                          ],
                        ),
                      ),
                      WholeWordText(
                        state.review ? l.reviewDone : l.lessonDone,
                        style: text.displaySmall!.copyWith(fontSize: 32),
                      ),
                      const SizedBox(height: 6),
                      WholeWordText(
                        state.review
                            ? l.reviewReviewed(state.learned)
                            : state.letterSet != null
                            ? l.lettersLearned(state.learned)
                            : l.lessonLearned(state.learned),
                        style: text.titleMedium!.copyWith(fontSize: 18, fontWeight: FontWeight.w700, color: c.inkSoft),
                      ),
                      const SizedBox(height: 26),
                      Ledge(
                        depth: 5,
                        radius: 22,
                        border: c.line,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(22, 12, 28, 12),
                          child: StreakFlame(
                            count: state.streak,
                            from: state.streakBefore,
                            label: l.lessonStreak,
                            size: _flame,
                            style: _oneLine(
                              context,
                              text.headlineSmall!.copyWith(fontSize: 28, color: c.coral.ink),
                              [l.lessonStreak(state.streakBefore), l.lessonStreak(state.streak)],
                              room.maxWidth - KiyoShape.gutter * 2 - 50,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        FootButton(label: l.lessonContinue, onPressed: () => leaveSession(context)),
      ],
    );
  }
}

const _flame = 44.0;

/// [style] made small enough that each of [labels] fits on one line beside the flame in [width]: the
/// streak's words must never wrap, which would split a Tamil word.
TextStyle _oneLine(BuildContext context, TextStyle style, List<String> labels, double width) {
  final scaler = MediaQuery.textScalerOf(context);
  // The flame and its gap, as StreakFlame sizes them.
  final flame = _flame * (scaler.scale(_flame) / _flame).clamp(1.0, 1.5);
  final room = width - flame * (100 / 120 + 0.3);
  var widest = 0.0;
  for (final label in labels) {
    final painter = TextPainter(
      text: TextSpan(text: label, style: DefaultTextStyle.of(context).style.merge(style)),
      textDirection: Directionality.of(context),
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    widest = math.max(widest, painter.width);
    painter.dispose();
  }
  if (widest <= room || room <= 0) return style;
  return style.copyWith(fontSize: style.fontSize! * room / widest * 0.98);
}

/// Soft rays behind the host, fading out from a warm disc.
class _Sunburst extends CustomPainter {
  const _Sunburst({required this.center, required this.ray, required this.disc});

  final Offset center;
  final Color ray;
  final Color disc;

  static const _rays = 14;

  @override
  void paint(Canvas canvas, Size size) {
    const reach = 600.0;
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [ray, ray.withValues(alpha: 0)],
        stops: const [0.15, 1],
      ).createShader(Rect.fromCircle(center: center, radius: 300));
    const half = math.pi / _rays * 0.55;
    for (var i = 0; i < _rays; i++) {
      final a = i * 2 * math.pi / _rays - math.pi / 2;
      canvas.drawPath(
        Path()
          ..moveTo(center.dx, center.dy)
          ..lineTo(center.dx + math.cos(a - half) * reach, center.dy + math.sin(a - half) * reach)
          ..lineTo(center.dx + math.cos(a + half) * reach, center.dy + math.sin(a + half) * reach)
          ..close(),
        paint,
      );
    }
    canvas.drawCircle(center, size.height * 0.36, Paint()..color = disc);
  }

  @override
  bool shouldRepaint(_Sunburst oldDelegate) =>
      oldDelegate.center != center || oldDelegate.ray != ray || oldDelegate.disc != disc;
}
