import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:kiyo/app/motion.dart';
import 'package:kiyo/app/theme.dart';
import 'package:kiyo/art/scene.dart';
import 'package:kiyo/core/content/content.dart';
import 'package:kiyo/features/lesson/cubit/session_cubit.dart';
import 'package:kiyo/features/lesson/widgets/cast.dart';
import 'package:kiyo/features/lesson/widgets/lesson_kit.dart';
import 'package:kiyo/l10n/app_localizations.dart';

/// Who stands where: the learner on the left mark, the one they talk with on the right.
(String, String?) standing(Lesson lesson) {
  final ids = lesson.cast.keys.toList();
  final learner = ids.contains(lesson.narrator) || ids.isEmpty ? lesson.narrator : ids.first;
  final partner = ids.where((id) => id != learner).firstOrNull;
  return (learner, partner);
}

/// The dialogue, line by line: the lesson's scene with the two speakers, the one speaking talking,
/// and their bubble with the line's four lines. Tapping the lines plays them again.
class DialogueView extends StatelessWidget {
  const DialogueView({super.key, required this.state, required this.speech});

  final SessionState state;
  final Speech? speech;

  /// The scene's height: a share of the screen's room, so the bubble fits under it, and never taller
  /// than wide, so both speakers stay in view.
  static double sceneHeight(double width, double room) {
    final most = math.min(width, 380.0);
    return (room * 0.45).clamp(math.min(220.0, most), most);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cubit = context.read<SessionCubit>();
    final lesson = state.lesson!;
    final line = state.currentLine;
    final (learner, partner) = standing(lesson);
    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, room) => SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(KiyoShape.gutter, 6, KiyoShape.gutter, 8),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final box = Size(constraints.maxWidth, sceneHeight(constraints.maxWidth, room.maxHeight));
                  final art = SceneStage.cover(box);
                  final mark = line.speaker.id == partner ? SceneStage.right : SceneStage.left;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox.fromSize(
                        size: box,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(28),
                          child: SceneView(
                            id: lesson.scene,
                            child: Stack(
                              children: [
                                _onMark(learner, SceneStage.left, seed: 3),
                                if (partner != null) _onMark(partner, SceneStage.right, seed: 7),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Transform.translate(
                        offset: const Offset(0, -6),
                        child: _LineBubble(
                          index: state.line,
                          line: line,
                          tail: art.left + mark.dx * art.width / SceneStage.size.width,
                          onPlay: cubit.play,
                          onSlow: () => cubit.play(slowly: true),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
        FootButton(label: l.lessonContinue, onPressed: cubit.next, onBack: state.canGoBack ? cubit.back : null),
      ],
    );
  }

  Widget _onMark(String id, Offset mark, {required int seed}) {
    final art = CastArt.ready(id);
    if (art == null) return const SizedBox.shrink();
    return Positioned.fromRect(
      rect: SceneStage.place(art.rig, mark),
      child: CastFigure(id: id, speech: speech, seed: seed),
    );
  }
}

class _LineBubble extends StatelessWidget {
  const _LineBubble({
    required this.index,
    required this.line,
    required this.tail,
    required this.onPlay,
    required this.onSlow,
  });

  final int index;
  final DialogueLine line;
  final double tail;
  final VoidCallback onPlay;
  final VoidCallback onSlow;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = KiyoColors.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final voiced = line.clip != null;
    final still = MediaQuery.disableAnimationsOf(context);
    return Bubble(
      tail: tail,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: c.teal.tint, borderRadius: BorderRadius.circular(10)),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(10, 3, 10, 4),
                      child: Text(
                        line.speaker.name.of(language),
                        style: Theme.of(context).textTheme.labelLarge!.copyWith(fontSize: 14, color: c.teal.ink),
                      ),
                    ),
                  ),
                ),
              ),
              SoundButton(
                key: const ValueKey('slow'),
                label: l.lessonSlow,
                onPressed: voiced ? onSlow : null,
                slow: true,
                size: 46,
              ),
              const SizedBox(width: 10),
              SoundButton(
                key: const ValueKey('play'),
                label: l.lessonPlay,
                onPressed: voiced ? onPlay : null,
                size: 58,
              ),
            ],
          ),
          const SizedBox(height: 4),
          AnimatedSwitcher(
            duration: still ? Duration.zero : Motion.blend,
            switchInCurve: Motion.blendCurve,
            // Only the new line fades in; two lines on top of each other read as a smudge.
            layoutBuilder: (current, previous) => current ?? const SizedBox.shrink(),
            child: GestureDetector(
              key: ValueKey(index),
              behavior: HitTestBehavior.opaque,
              onTap: voiced ? onPlay : null,
              child: PhraseLines(phrase: line.phrase),
            ),
          ),
        ],
      ),
    );
  }
}
