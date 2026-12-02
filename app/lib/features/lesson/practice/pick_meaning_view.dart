import 'package:flutter/material.dart';

import 'package:kiyo/features/lesson/cubit/session_cubit.dart';
import 'package:kiyo/features/lesson/exercises.dart';
import 'package:kiyo/features/lesson/practice/practice_kit.dart';
import 'package:kiyo/l10n/app_localizations.dart';

/// Listen and pick the meaning: the speaker says the phrase, the four meanings in the app's language.
class PickMeaningView extends StatelessWidget {
  const PickMeaningView({super.key, required this.question, required this.state});

  final PickMeaning question;
  final SessionState state;

  @override
  Widget build(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        QuestionHeader(title: AppLocalizations.of(context).practicePickMeaning, state: state),
        const SizedBox(height: 24),
        AnswerGrid(
          labels: [for (final option in question.options) option.of(language)],
          answer: question.answer,
          state: state,
        ),
      ],
    );
  }
}
