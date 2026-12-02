import 'package:flutter/material.dart';

import 'package:kiyo/core/content/content.dart';

/// A sign word drawn on its board: [sign]'s kind gives the shape and colours, a word without a sign is drawn on a
/// plain notice. A stand-in until the drawn boards land (docs/ARCHITECTURE.md, Letters and signs).
class SignBoard extends StatelessWidget {
  const SignBoard({super.key, required this.word, this.sign});

  final Phrase word;
  final Sign? sign;

  @override
  Widget build(BuildContext context) => Text(word.si, textAlign: TextAlign.center);
}
