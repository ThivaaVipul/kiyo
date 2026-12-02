import 'package:flutter/material.dart';

import 'package:kiyo/app/theme.dart';
import 'package:kiyo/features/lesson/widgets/lesson_kit.dart';
import 'package:kiyo/l10n/app_localizations.dart';
import 'package:kiyo/ui/ledge.dart';

/// A cast member on the left, cropped above the head, and a speech bubble pointing at them with the
/// play and slow buttons, and [below] them, what was said.
class SpeakerRow extends StatelessWidget {
  const SpeakerRow({super.key, required this.figure, required this.onPlay, required this.onSlow, this.below});

  final Widget figure;
  final VoidCallback? onPlay;
  final VoidCallback? onSlow;
  final Widget? below;

  /// The share of the figure's stage kept: the room above the head is for jumps, which these don't do.
  static const _kept = 0.8;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth * 0.42).clamp(120.0, 180.0);
        return Row(
          children: [
            SizedBox(
              width: width,
              child: ClipRect(
                child: Align(alignment: Alignment.bottomCenter, heightFactor: _kept, child: figure),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _SoundBubble(onPlay: onPlay, onSlow: onSlow, below: below),
            ),
          ],
        );
      },
    );
  }
}

class _SoundBubble extends StatelessWidget {
  const _SoundBubble({required this.onPlay, required this.onSlow, this.below});

  final VoidCallback? onPlay;
  final VoidCallback? onSlow;
  final Widget? below;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = KiyoColors.of(context);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Ledge(
          depth: 5,
          radius: KiyoShape.radiusLarge,
          border: c.line,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 16, 14, 18),
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Sized so the play button, the gap and the slow button (0.58 of it) fit side by side.
                final big = ((constraints.maxWidth - 12) / 1.58).clamp(44.0, 84.0);
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SoundButton(key: const ValueKey('play'), label: l.lessonPlay, onPressed: onPlay, size: big),
                        const SizedBox(width: 12),
                        SoundButton(
                          key: const ValueKey('slow'),
                          label: l.lessonSlow,
                          onPressed: onSlow,
                          slow: true,
                          size: big * 0.58,
                        ),
                      ],
                    ),
                    if (below case final below?) ...[const SizedBox(height: 12), below],
                  ],
                );
              },
            ),
          ),
        ),
        // The tail points left, at the speaker's face.
        const Positioned(
          left: -21,
          top: 0,
          bottom: 5,
          child: Center(
            child: RotatedBox(quarterTurns: 3, child: BubbleTail(size: Size(34, 22))),
          ),
        ),
      ],
    );
  }
}
