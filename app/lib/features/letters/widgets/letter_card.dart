import 'package:flutter/material.dart';

import 'package:kiyo/core/content/content.dart';

/// One letter of a set: the Sinhala letter large, its Tamil letter and its English letters, and a word of the set
/// that uses it. A stand-in until the drawn cards land (docs/ARCHITECTURE.md, Letters and signs).
class LetterCard extends StatelessWidget {
  const LetterCard({super.key, required this.letter, this.example});

  final LetterItem letter;
  final Phrase? example;

  @override
  Widget build(BuildContext context) =>
      Column(mainAxisSize: MainAxisSize.min, children: [Text(letter.si), Text(letter.ta), Text(letter.en)]);
}
