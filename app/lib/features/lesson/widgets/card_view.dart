import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:kiyo/app/motion.dart';
import 'package:kiyo/app/theme.dart';
import 'package:kiyo/core/content/content.dart';
import 'package:kiyo/core/report/report_mistake.dart';
import 'package:kiyo/features/lesson/cubit/session_cubit.dart';
import 'package:kiyo/features/lesson/exercises.dart';
import 'package:kiyo/features/lesson/widgets/cast.dart';
import 'package:kiyo/features/lesson/widgets/lesson_kit.dart';
import 'package:kiyo/features/lesson/widgets/speaker_row.dart';
import 'package:kiyo/l10n/app_localizations.dart';
import 'package:kiyo/ui/ledge.dart';
import 'package:kiyo/ui/whole_word_text.dart';

/// A phrase card: the narrator says it, the card shows its four lines and its tip, and a phrase can
/// be reported. Tapping the lines plays them again.
class CardView extends StatelessWidget {
  const CardView({super.key, required this.state, required this.speech});

  final SessionState state;
  final Speech? speech;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cubit = context.read<SessionCubit>();
    final phrase = state.currentCard;
    final (speaker, clip) = narrationOf(state.lesson!, phrase);
    final voiced = clip != null;
    final still = MediaQuery.disableAnimationsOf(context);
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(KiyoShape.gutter, 6, KiyoShape.gutter, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SpeakerRow(
                  figure: CastFigure(id: speaker, speech: speech, seed: 5),
                  onPlay: voiced ? cubit.play : null,
                  onSlow: voiced ? () => cubit.play(slowly: true) : null,
                ),
                const SizedBox(height: 18),
                AnimatedSwitcher(
                  duration: still ? Duration.zero : Motion.blend,
                  switchInCurve: Motion.blendCurve,
                  // Only the new card fades in; two cards on top of each other read as a smudge.
                  layoutBuilder: (current, previous) => current ?? const SizedBox.shrink(),
                  child: _Card(key: ValueKey(state.card), phrase: phrase, onPlay: voiced ? cubit.play : null),
                ),
              ],
            ),
          ),
        ),
        FootButton(label: l.lessonContinue, onPressed: cubit.next, onBack: state.canGoBack ? cubit.back : null),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({super.key, required this.phrase, required this.onPlay});

  final Phrase phrase;
  final VoidCallback? onPlay;

  @override
  Widget build(BuildContext context) {
    final c = KiyoColors.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final tip = phrase.tip;
    final reporter = context.read<MistakeReporter>();
    return Ledge(
      depth: 5,
      radius: KiyoShape.radiusLarge,
      border: c.line,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 18, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onPlay,
              child: PhraseLines(phrase: phrase),
            ),
            if (tip != null) ...[const SizedBox(height: 16), _Tip(text: tip.of(language))],
            if (reporter.enabled)
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: _ReportButton(phrase: phrase, reporter: reporter),
              )
            else
              const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

/// A phrase's tip: a lit bulb and one line, on a mango wash.
class _Tip extends StatelessWidget {
  const _Tip({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = KiyoColors.of(context);
    final style = Theme.of(context).textTheme.bodyLarge!.copyWith(color: c.mango.ink, fontWeight: FontWeight.w700);
    return DecoratedBox(
      decoration: BoxDecoration(color: c.mango.tint, borderRadius: BorderRadius.circular(KiyoShape.radiusSmall)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(Icons.lightbulb_rounded, size: 22, color: c.mango.edge),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: WholeWordText(text, style: style, textAlign: TextAlign.start),
            ),
          ],
        ),
      ),
    );
  }
}

/// The small Report a mistake action; says so when no email app opened.
class _ReportButton extends StatelessWidget {
  const _ReportButton({required this.phrase, required this.reporter});

  final Phrase phrase;
  final MistakeReporter reporter;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = KiyoColors.of(context);
    return TextButton.icon(
      key: const ValueKey('report'),
      style: TextButton.styleFrom(
        foregroundColor: c.inkSoft,
        textStyle: Theme.of(context).textTheme.labelMedium,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      icon: const Icon(Icons.flag_outlined, size: 18),
      label: Text(l.lessonReport),
      onPressed: () async {
        final messenger = ScaffoldMessenger.of(context);
        final opened = await reporter.report(phrase, prompt: l.lessonReportPrompt);
        if (!opened) messenger.showSnackBar(SnackBar(content: Text(l.lessonReportNoEmail)));
      },
    );
  }
}
