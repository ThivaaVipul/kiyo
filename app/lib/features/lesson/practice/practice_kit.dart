import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:kiyo/app/motion.dart';
import 'package:kiyo/app/theme.dart';
import 'package:kiyo/art/motions.dart';
import 'package:kiyo/core/content/content.dart';
import 'package:kiyo/features/lesson/cubit/session_cubit.dart';
import 'package:kiyo/features/lesson/exercises.dart';
import 'package:kiyo/features/lesson/widgets/cast.dart';
import 'package:kiyo/features/lesson/widgets/lesson_kit.dart';
import 'package:kiyo/features/lesson/widgets/speaker_row.dart';
import 'package:kiyo/ui/answer_choice.dart';
import 'package:kiyo/ui/ledge.dart';
import 'package:kiyo/ui/whole_word_text.dart';

/// A question's title over its speaker, who stands beside the play and slow buttons with [below]
/// under them. Once the answer is checked the speaker perks up at a right answer and droops at a miss.
class QuestionHeader extends StatelessWidget {
  const QuestionHeader({super.key, required this.title, required this.state, this.below});

  final String title;
  final SessionState state;
  final Widget? below;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SessionCubit>();
    final question = state.current;
    final voiced = question.clip != null;
    final action = switch (state.right) {
      null => null,
      true => CharacterAction.happy,
      false => CharacterAction.sad,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WholeWordText(
          title,
          style: Theme.of(context).textTheme.headlineSmall!.copyWith(fontSize: 22, height: 1.4),
          textAlign: TextAlign.start,
        ),
        const SizedBox(height: 10),
        SpeakerRow(
          figure: CastFigure(
            id: question.speaker,
            speech: SessionSpeech.of(context),
            action: action,
            cue: state.exercise,
            seed: 5,
          ),
          onPlay: voiced ? cubit.play : null,
          onSlow: voiced ? () => cubit.play(slowly: true) : null,
          below: below,
        ),
      ],
    );
  }
}

/// The options of a pick question, two to a row while every one fits on a line there, otherwise one
/// to a row. Once checked, the right option is marked, and a wrong pick beside it.
class AnswerGrid extends StatelessWidget {
  const AnswerGrid({super.key, required this.labels, required this.answer, required this.state, this.columns = 2});

  final List<String> labels;
  final int answer;
  final SessionState state;
  final int columns;

  static const gap = 12.0;

  AnswerState _stateOf(int i) {
    if (state.right == null) return state.choice == i ? AnswerState.selected : AnswerState.idle;
    if (i == answer) return AnswerState.right;
    return i == state.choice ? AnswerState.wrong : AnswerState.idle;
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SessionCubit>();
    final checked = state.right != null;
    Widget option(int i) => BringIntoView(
      when: checked && i == answer,
      child: AnswerChoice(
        key: ValueKey('option-${state.exercise}-$i'),
        label: labels[i],
        state: _stateOf(i),
        // After a miss the right option shows calmly; only a right pick celebrates.
        celebrate: i == state.choice,
        onTap: checked ? null : () => cubit.choose(i),
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final half = (constraints.maxWidth - gap) / 2;
        final paired = columns == 2 && labels.every((label) => _fitsOneLine(context, label, half));
        if (!paired) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < labels.length; i++) ...[if (i > 0) const SizedBox(height: gap), option(i)],
            ],
          );
        }
        return Column(
          children: [
            for (var row = 0; row < labels.length; row += 2) ...[
              if (row > 0) const SizedBox(height: gap),
              Row(
                children: [
                  Expanded(child: option(row)),
                  const SizedBox(width: gap),
                  Expanded(child: row + 1 < labels.length ? option(row + 1) : const SizedBox.shrink()),
                ],
              ),
            ],
          ],
        );
      },
    );
  }

  /// Whether [label] fits on one line of an option [width] wide, set as AnswerChoice sets it.
  static bool _fitsOneLine(BuildContext context, String label, double width) {
    if (label.contains('\n')) return false;
    final style = DefaultTextStyle.of(
      context,
    ).style.merge(Theme.of(context).textTheme.titleMedium!.copyWith(fontSize: 19));
    final painter = TextPainter(
      text: TextSpan(text: label, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    // The option's padding and border take this much of its width.
    final fits = painter.width <= width - 30;
    painter.dispose();
    return fits;
  }
}

/// Scrolls [child] into view once [when] turns true: the verdict takes room at the foot of the
/// screen and may cover what it is about.
class BringIntoView extends StatefulWidget {
  const BringIntoView({super.key, required this.when, required this.child});

  final bool when;
  final Widget child;

  @override
  State<BringIntoView> createState() => _BringIntoViewState();
}

class _BringIntoViewState extends State<BringIntoView> {
  @override
  void didUpdateWidget(BringIntoView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.when || oldWidget.when) return;
    // After this frame's layout, which gives the verdict its room.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final still = MediaQuery.disableAnimationsOf(context);
      unawaited(
        Scrollable.ensureVisible(
          context,
          duration: still ? Duration.zero : Motion.panelRise,
          curve: Motion.blendCurve,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// A line as someone says it: the Sinhala, and under it the helper letters in the app's language.
class SaidLine extends StatelessWidget {
  const SaidLine({super.key, required this.phrase, this.size = 24});

  final Phrase phrase;

  /// The Sinhala's size; the helper line is set smaller.
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = KiyoColors.of(context);
    final language = Localizations.localeOf(context).languageCode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WholeWordText(phrase.si, style: sinhalaStyle(c, size)),
        if (language == 'en')
          WholeWordText(
            phrase.lettersEn,
            style: Theme.of(context).textTheme.bodyLarge!.copyWith(color: c.inkSoft, fontWeight: FontWeight.w700),
          )
        else
          HelperLetters(
            phrase.lettersTa,
            style: tamilStyle(c, size * 0.66, color: c.inkSoft),
            markColor: c.muted,
            textAlign: TextAlign.center,
          ),
      ],
    );
  }
}

/// The room [child] takes, with nothing drawn, read out or tappable there.
Widget spaceFor(Widget child) =>
    Visibility(visible: false, maintainSize: true, maintainAnimation: true, maintainState: true, child: child);

/// A word tile: the Sinhala word, its helper letters small under it. [tone] colours it once the
/// sentence is checked; [hollow] keeps its size but shows only the gap it left.
class WordTile extends StatelessWidget {
  const WordTile({super.key, required this.tile, this.onTap, this.tone, this.hollow = false});

  final Tile tile;
  final VoidCallback? onTap;
  final KiyoTone? tone;
  final bool hollow;

  static const depth = 4.0;

  @override
  Widget build(BuildContext context) {
    final c = KiyoColors.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final letters = tile.letters(language);
    final tone = this.tone;
    final soft = tone?.ink ?? c.inkSoft;
    final content = Padding(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          WholeWordText(tile.si, style: sinhalaStyle(c, 23).copyWith(color: tone?.ink)),
          if (letters != null)
            language == 'en'
                ? WholeWordText(letters, style: Theme.of(context).textTheme.labelMedium!.copyWith(color: soft))
                : HelperLetters(
                    letters,
                    style: tamilStyle(c, 13, color: soft, weight: FontWeight.w600),
                    markColor: c.muted,
                    textAlign: TextAlign.center,
                  ),
        ],
      ),
    );
    if (hollow) {
      return DecoratedBox(
        decoration: BoxDecoration(color: c.sunken, borderRadius: BorderRadius.circular(KiyoShape.radiusSmall)),
        child: Padding(
          padding: const EdgeInsets.only(bottom: depth),
          child: spaceFor(content),
        ),
      );
    }
    return Semantics(
      button: onTap != null,
      child: Ledge(
        face: tone?.tint ?? c.surface,
        edge: tone?.color ?? c.ledge,
        border: tone?.color ?? c.line,
        depth: depth,
        radius: KiyoShape.radiusSmall,
        onTap: onTap,
        child: content,
      ),
    );
  }
}
