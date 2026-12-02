import 'package:flutter/material.dart';

import 'package:kiyo/features/lesson/cubit/session_cubit.dart';
import 'package:kiyo/features/lesson/exercises.dart';
import 'package:kiyo/features/lesson/practice/practice_kit.dart';
import 'package:kiyo/features/lesson/widgets/lesson_kit.dart';
import 'package:kiyo/l10n/app_localizations.dart';

/// Listen and reply: a line from the dialogue, said by its speaker, then the lines that could answer
/// it, each in Sinhala over its helper letters.
class PickReplyView extends StatelessWidget {
  const PickReplyView({super.key, required this.question, required this.state});

  final PickReply question;
  final SessionState state;

  @override
  Widget build(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        QuestionHeader(
          title: AppLocalizations.of(context).practicePickReply,
          state: state,
          below: SaidLine(phrase: question.prompt),
        ),
        const SizedBox(height: 24),
        AnswerGrid(
          labels: [for (final option in question.options) '${option.si}\n${plainLetters(lettersOf(option, language))}'],
          answer: question.answer,
          state: state,
          columns: 1,
        ),
      ],
    );
  }
}
