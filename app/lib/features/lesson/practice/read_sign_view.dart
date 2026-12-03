import 'package:flutter/material.dart';

import 'package:kiyo/features/lesson/cubit/session_cubit.dart';
import 'package:kiyo/features/lesson/exercises.dart';
import 'package:kiyo/features/lesson/practice/practice_kit.dart';
import 'package:kiyo/features/signs/sign_board.dart';
import 'package:kiyo/l10n/app_localizations.dart';
import 'package:kiyo/ui/whole_word_text.dart';

/// Read the sign: a sign word on its board, and four meanings in the app's language to pick from. Nothing plays
/// before the answer, since the point is reading; the cubit says the word once it is read right.
class ReadSignView extends StatelessWidget {
  const ReadSignView({super.key, required this.question, required this.state});

  final ReadSign question;
  final SessionState state;

  @override
  Widget build(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WholeWordText(
          AppLocalizations.of(context).practiceReadSign,
          style: Theme.of(context).textTheme.headlineSmall!.copyWith(fontSize: 22, height: 1.4),
          textAlign: TextAlign.start,
        ),
        const SizedBox(height: 22),
        Center(
          child: SignBoard(word: question.phrase, sign: question.sign),
        ),
        const SizedBox(height: 28),
        AnswerGrid(
          labels: [for (final option in question.options) option.of(language)],
          answer: question.answer,
          state: state,
        ),
      ],
    );
  }
}
