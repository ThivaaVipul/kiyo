import 'package:flutter/material.dart';

import 'package:kiyo/features/lesson/cubit/session_cubit.dart';
import 'package:kiyo/features/lesson/exercises.dart';
import 'package:kiyo/features/lesson/practice/practice_kit.dart';
import 'package:kiyo/features/lesson/widgets/lesson_kit.dart';
import 'package:kiyo/features/letters/widgets/letter_card.dart';
import 'package:kiyo/l10n/app_localizations.dart';
import 'package:kiyo/ui/whole_word_text.dart';

/// Pick the letter: a Sinhala letter large on its tile, and four sounds to pick from, in Tamil letters (English
/// letters in English). Letters have no clips, so nothing is said.
class PickLetterView extends StatelessWidget {
  const PickLetterView({super.key, required this.question, required this.state});

  final PickLetter question;
  final SessionState state;

  @override
  Widget build(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WholeWordText(
          AppLocalizations.of(context).practicePickLetter,
          style: Theme.of(context).textTheme.headlineSmall!.copyWith(fontSize: 22, height: 1.4),
          textAlign: TextAlign.start,
        ),
        const SizedBox(height: 22),
        Center(child: LetterTile(letter: question.phrase.si, size: 112, raised: true)),
        const SizedBox(height: 30),
        AnswerGrid(
          labels: [for (final option in question.options) plainLetters(option.of(language))],
          answer: question.answer,
          state: state,
        ),
      ],
    );
  }
}
