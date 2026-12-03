import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:kiyo/app/motion.dart';
import 'package:kiyo/app/theme.dart';
import 'package:kiyo/features/lesson/cubit/session_cubit.dart';
import 'package:kiyo/features/lesson/exercises.dart';
import 'package:kiyo/features/lesson/practice/build_sentence_view.dart';
import 'package:kiyo/features/lesson/practice/pick_letter_view.dart';
import 'package:kiyo/features/lesson/practice/pick_meaning_view.dart';
import 'package:kiyo/features/lesson/practice/pick_reply_view.dart';
import 'package:kiyo/features/lesson/practice/read_sign_view.dart';
import 'package:kiyo/features/lesson/practice/say_phrase_view.dart';
import 'package:kiyo/features/lesson/widgets/lesson_kit.dart';
import 'package:kiyo/l10n/app_localizations.dart';
import 'package:kiyo/ui/feedback_panel.dart';
import 'package:kiyo/ui/kiyo_button.dart';

/// The practice stage, for the [SessionCubit] above it: the session's bar, the current question, and
/// Check (for a Say question, Can't speak now), which gives way to the verdict once the answer is checked. The
/// cubit plays the clips and the right and wrong sounds.
class PracticeView extends StatelessWidget {
  const PracticeView({super.key});

  @override
  Widget build(BuildContext context) => BlocBuilder<SessionCubit, SessionState>(
    // The session moves on to done without this view, so it never draws a state past practice.
    buildWhen: (_, now) => now.stage == SessionStage.practice,
    builder: (context, state) => _Question(state: state),
  );
}

class _Question extends StatelessWidget {
  const _Question({required this.state});

  final SessionState state;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cubit = context.read<SessionCubit>();
    final language = Localizations.localeOf(context).languageCode;
    final still = MediaQuery.disableAnimationsOf(context);
    final question = state.current;
    final phrase = question.phrase;
    final right = state.right;
    return LayoutBuilder(
      builder: (context, constraints) => Column(
        children: [
          SessionTopBar(progress: state.progress),
          Expanded(
            child: AnimatedSwitcher(
              duration: still ? Duration.zero : Motion.blend,
              switchInCurve: Motion.blendCurve,
              layoutBuilder: (current, previous) => Stack(fit: StackFit.expand, children: [...previous, ?current]),
              child: SingleChildScrollView(
                // Each question starts at the top, while the last one fades out as it was.
                key: ValueKey(state.exercise),
                padding: const EdgeInsets.fromLTRB(KiyoShape.gutter, 8, KiyoShape.gutter, 16),
                child: switch (question) {
                  final PickMeaning pick => PickMeaningView(question: pick, state: state),
                  final BuildSentence build => BuildSentenceView(question: build, state: state),
                  final PickReply reply => PickReplyView(question: reply, state: state),
                  final PickLetter pick => PickLetterView(question: pick, state: state),
                  final ReadSign read => ReadSignView(question: read, state: state),
                  final SayPhrase say => SayPhraseView(question: say, state: state),
                },
              ),
            ),
          ),
          if (right == null && question is SayPhrase)
            FootButton(
              key: const ValueKey('skip-speaking'),
              label: l.practiceSaySkip,
              tone: KiyoButtonTone.plain,
              onPressed: cubit.skipSpeaking,
            )
          else if (right == null)
            FootButton(
              key: const ValueKey('check'),
              label: l.practiceCheck,
              onPressed: state.answered ? cubit.check : null,
            )
          else
            ConstrainedBox(
              // At the largest text on a small phone a long answer outgrows the screen; it scrolls then.
              constraints: BoxConstraints(maxHeight: constraints.maxHeight * 0.85),
              child: SingleChildScrollView(
                // Unclipped, so the verdict can overshoot its place as it rises.
                clipBehavior: Clip.none,
                child: FeedbackPanel(
                  key: ValueKey('verdict-${state.exercise}'),
                  right: right,
                  title: right
                      ? l.practiceRight
                      : question is SayPhrase
                      ? l.practiceSayMissed
                      : l.practiceAnswer,
                  line: right
                      // A letter's meaning is its Tamil letter, which can carry the "ae" mark.
                      ? '${phrase.si}  =  ${plainLetters(phrase.meaning.of(language))}'
                      : '${phrase.si}\n${plainLetters(lettersOf(phrase, language))}',
                  continueLabel: l.lessonContinue,
                  onContinue: cubit.next,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
