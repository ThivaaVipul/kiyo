import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:kiyo/app/theme.dart';
import 'package:kiyo/features/lesson/cubit/session_cubit.dart';
import 'package:kiyo/features/lesson/exercises.dart';
import 'package:kiyo/features/lesson/practice/practice_kit.dart';
import 'package:kiyo/l10n/app_localizations.dart';
import 'package:kiyo/ui/mic_button.dart';
import 'package:kiyo/ui/whole_word_text.dart';

/// Speak and check: the speaker says the phrase, shown over its helper letters and meaning, and the learner says it
/// into the microphone. The line under the button says it is listening or what the last try came to, with what was
/// heard after a miss, and until the microphone is allowed, one more says the voice goes to Google.
class SayPhraseView extends StatelessWidget {
  const SayPhraseView({super.key, required this.question, required this.state});

  final SayPhrase question;
  final SessionState state;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = KiyoColors.of(context);
    final text = Theme.of(context).textTheme;
    final cubit = context.read<SessionCubit>();
    final language = Localizations.localeOf(context).languageCode;
    final checked = state.right != null;
    final status = switch ((state.listening, state.hint)) {
      (true, _) => l.practiceSayListening,
      (false, SayHint.again) => l.practiceSayAgain,
      (false, SayHint.nothing) => l.practiceSayNothing,
      (false, null) => l.practiceSayTap,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        QuestionHeader(
          title: l.practiceSay,
          state: state,
          below: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SaidLine(phrase: question.phrase),
              const SizedBox(height: 6),
              WholeWordText(question.phrase.meaning.of(language), style: text.bodyLarge!.copyWith(color: c.inkSoft)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: MicButton(
            key: const ValueKey('mic'),
            listening: state.listening,
            level: cubit.level,
            label: state.listening ? l.practiceSayStop : l.practiceSayTap,
            onPressed: checked ? null : cubit.speak,
          ),
        ),
        if (!checked) ...[
          // Idle, it repeats the button's own label.
          ExcludeSemantics(
            excluding: !state.listening && state.hint == null,
            child: WholeWordText(
              status,
              key: const ValueKey('say-status'),
              style: text.titleMedium!.copyWith(color: state.hint == null ? c.inkSoft : c.coral.ink),
            ),
          ),
          if (state.heard case final heard? when !state.listening && state.hint == SayHint.again) ...[
            const SizedBox(height: 6),
            WholeWordText(
              l.practiceSayHeard(heard),
              key: const ValueKey('say-heard'),
              style: text.bodyLarge!.copyWith(color: c.muted),
            ),
          ],
          if (!state.micAllowed) ...[
            const SizedBox(height: 10),
            WholeWordText(l.practiceSayGoogle, style: text.bodyMedium!.copyWith(color: c.muted)),
          ],
        ],
      ],
    );
  }
}
