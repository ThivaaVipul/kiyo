import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:kiyo/app/theme.dart';
import 'package:kiyo/features/lesson/cubit/session_cubit.dart';
import 'package:kiyo/features/lesson/exercises.dart';
import 'package:kiyo/features/lesson/practice/practice_kit.dart';
import 'package:kiyo/l10n/app_localizations.dart';
import 'package:kiyo/ui/whole_word_text.dart';

/// Build the sentence: the speaker who says it, the meaning to build, the sentence so far on a
/// sunken line, and the shuffled word tiles below it. A tile moves up when tapped and back down when
/// tapped again; its place below stays as a hollow.
class BuildSentenceView extends StatelessWidget {
  const BuildSentenceView({super.key, required this.question, required this.state});

  final BuildSentence question;
  final SessionState state;

  static const _spacing = 10.0;

  /// The tiles in the sentence's own order.
  List<Tile> get _inOrder {
    final left = [...question.tiles];
    return [for (final word in question.words) left.removeAt(left.indexWhere((tile) => tile.si == word))];
  }

  @override
  Widget build(BuildContext context) {
    final c = KiyoColors.of(context);
    final cubit = context.read<SessionCubit>();
    final language = Localizations.localeOf(context).languageCode;
    final checked = state.right != null;
    final placed = state.placed;
    final tone = switch (state.right) {
      null => null,
      true => c.teal,
      false => c.coral,
    };
    Widget line(List<Widget> tiles) => Wrap(spacing: _spacing, runSpacing: _spacing, children: tiles);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        QuestionHeader(title: AppLocalizations.of(context).practiceBuild, state: state),
        const SizedBox(height: 14),
        WholeWordText(
          question.phrase.meaning.of(language),
          style: Theme.of(context).textTheme.titleLarge!.copyWith(color: c.teal.ink),
          textAlign: TextAlign.start,
        ),
        const SizedBox(height: 14),
        BringIntoView(
          when: checked,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: c.sunken.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(KiyoShape.radius),
            ),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Stack(
                children: [
                  // Room for the finished sentence, so the tiles below stay put while it is built.
                  spaceFor(line([for (final tile in _inOrder) WordTile(tile: tile)])),
                  line([
                    for (final (slot, tile) in placed.indexed)
                      WordTile(
                        key: ValueKey('placed-${state.exercise}-$tile'),
                        tile: question.tiles[tile],
                        tone: tone,
                        onTap: checked ? null : () => cubit.remove(slot),
                      ),
                  ]),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 22),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: _spacing,
          runSpacing: _spacing,
          children: [
            for (final (i, tile) in question.tiles.indexed)
              WordTile(
                key: ValueKey('tile-${state.exercise}-$i'),
                tile: tile,
                hollow: placed.contains(i),
                onTap: checked || placed.contains(i) ? null : () => cubit.place(i),
              ),
          ],
        ),
      ],
    );
  }
}
