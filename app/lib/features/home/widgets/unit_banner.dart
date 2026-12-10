import 'package:flutter/material.dart';

import 'package:kiyo/app/theme.dart';
import 'package:kiyo/art/motions.dart';
import 'package:kiyo/features/home/widgets/cast_figure.dart';
import 'package:kiyo/l10n/app_localizations.dart';
import 'package:kiyo/ui/ledge.dart';
import 'package:kiyo/ui/whole_word_text.dart';

/// Unit titles by the unit ids lessons give (content/lessons). A unit missing here shows its number as its title.
String? unitTitle(AppLocalizations l10n, String unit) => switch (unit) {
  'first-words' => l10n.unitFirstWords,
  'getting-around' => l10n.unitGettingAround,
  'shops-and-food' => l10n.unitShopsAndFood,
  'study-and-work' => l10n.unitStudyAndWork,
  'living-there' => l10n.unitLivingThere,
  _ => null,
};

/// A unit's teal banner: its number and title, and with [guide] Kavya greeting from behind its lower edge.
class UnitBanner extends StatelessWidget {
  const UnitBanner({super.key, required this.number, required this.title, this.guide = false});

  final int number;
  final String? title;
  final bool guide;

  static const _depth = 6.0;
  static const _minHeight = 122.0;

  /// Kavya's stage, and how much of it shows above the banner's lower edge: head and shoulders, rising above the
  /// banner's top.
  static const _stage = Size(172, 258);
  static const _shown = 230.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = KiyoColors.of(context);
    final text = Theme.of(context).textTheme;
    final unit = l10n.homeUnit(number);
    final title = this.title;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Ledge(
          face: c.teal.face,
          edge: c.teal.edge,
          depth: _depth,
          radius: KiyoShape.radiusLarge,
          child: CustomPaint(
            painter: guide
                ? _Spotlight(color: Colors.white.withValues(alpha: 0.1), direction: Directionality.of(context))
                : null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: _minHeight, minWidth: double.infinity),
              child: Padding(
                padding: EdgeInsetsDirectional.fromSTEB(22, 22, guide ? 140 : 22, 22),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (title != null) ...[
                      DecoratedBox(
                        decoration: BoxDecoration(color: c.teal.edge, borderRadius: BorderRadius.circular(10)),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(10, 3, 10, 4),
                          child: Text(unit, style: text.labelMedium!.copyWith(color: Colors.white)),
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    WholeWordText(
                      title ?? unit,
                      textAlign: TextAlign.start,
                      style: text.headlineSmall!.copyWith(fontSize: 26, height: 1.25, color: Colors.white),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (guide)
          PositionedDirectional(
            end: -6,
            bottom: _depth,
            width: _stage.width,
            height: _shown,
            child: ExcludeSemantics(
              child: ClipRect(
                clipper: const _AboveBottom(),
                child: OverflowBox(
                  alignment: Alignment.topCenter,
                  minWidth: _stage.width,
                  maxWidth: _stage.width,
                  minHeight: _stage.height,
                  maxHeight: _stage.height,
                  child: const CastFigure(id: 'kavya', action: CharacterAction.happy),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Clips only below the box, so a figure can rise above it.
class _AboveBottom extends CustomClipper<Rect> {
  const _AboveBottom();

  @override
  Rect getClip(Size size) => Rect.fromLTRB(-size.width, -size.height, size.width * 2, size.height);

  @override
  bool shouldReclip(_AboveBottom oldClipper) => false;
}

/// A soft pool of light behind the guide, inside the banner's rounded face.
class _Spotlight extends CustomPainter {
  const _Spotlight({required this.color, required this.direction});

  final Color color;
  final TextDirection direction;

  @override
  void paint(Canvas canvas, Size size) {
    final face = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(KiyoShape.radiusLarge));
    final x = direction == TextDirection.rtl ? 80.0 : size.width - 80;
    canvas
      ..save()
      ..clipRRect(face)
      ..drawCircle(Offset(x, size.height + 6), 92, Paint()..color = color)
      ..restore();
  }

  @override
  bool shouldRepaint(_Spotlight old) => old.color != color || old.direction != direction;
}
