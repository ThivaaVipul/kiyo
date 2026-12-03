import 'package:flutter/material.dart';

import 'package:kiyo/app/theme.dart';
import 'package:kiyo/core/content/content.dart';
import 'package:kiyo/features/lesson/widgets/lesson_kit.dart';
import 'package:kiyo/ui/ledge.dart';
import 'package:kiyo/ui/whole_word_text.dart';

/// One letter of a set, as a card: the Sinhala letter large on its tile, its Tamil letter (the marks small, as the
/// phrase cards draw them) and its English letters under it, and, when the set has one, a word that uses it, the
/// letter picked out in colour, with its meaning in the app's language.
class LetterCard extends StatelessWidget {
  const LetterCard({super.key, required this.letter, this.example});

  final LetterItem letter;
  final Phrase? example;

  @override
  Widget build(BuildContext context) {
    final c = KiyoColors.of(context);
    final text = Theme.of(context).textTheme;
    final language = Localizations.localeOf(context).languageCode;
    final example = this.example;
    return Ledge(
      depth: 5,
      radius: KiyoShape.radiusLarge,
      border: c.line,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: LetterTile(letter: letter.si)),
            const SizedBox(height: 14),
            // Side by side while they fit, one under the other at large text; the faces tell them apart.
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 24,
              children: [
                HelperLetters(letter.ta, style: tamilStyle(c, 40), markColor: c.inkSoft, textAlign: TextAlign.center),
                WholeWordText(
                  letter.en,
                  style: text.headlineSmall!.copyWith(fontSize: 30, fontWeight: FontWeight.w800, color: c.inkSoft),
                ),
              ],
            ),
            if (example != null) ...[
              const SizedBox(height: 18),
              const Dashes(),
              const SizedBox(height: 14),
              _Example(word: example.si, letter: letter.si),
              WholeWordText(
                example.meaning.of(language),
                style: text.titleMedium!.copyWith(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: c.teal.ink,
                  height: 1.35,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A Sinhala letter large on its tile: a soft one inside a card, or a raised one on its own, as Pick the letter
/// asks it. A wide letter widens the tile and shrinks to fit the line rather than breaking.
class LetterTile extends StatelessWidget {
  const LetterTile({super.key, required this.letter, this.size = 104, this.raised = false});

  final String letter;

  /// The letter's size before the phone's text scale.
  final double size;
  final bool raised;

  @override
  Widget build(BuildContext context) {
    final c = KiyoColors.of(context);
    final side = size * 1.5;
    final glyph = ConstrainedBox(
      constraints: BoxConstraints(minWidth: side, minHeight: side),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: size * 0.24),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          // Sinhala letters sit low in their line, which leaves room above for the vowel signs; lifted, they look
          // centred on the tile.
          child: Transform.translate(
            offset: Offset(0, -size * 0.06),
            child: WholeWordText(letter, style: sinhalaStyle(c, size), minScale: 0.4),
          ),
        ),
      ),
    );
    if (!raised) {
      return DecoratedBox(
        decoration: BoxDecoration(color: c.teal.tint, borderRadius: BorderRadius.circular(KiyoShape.radiusLarge + 4)),
        child: glyph,
      );
    }
    return Ledge(depth: 6, radius: KiyoShape.radiusLarge + 4, border: c.line, child: glyph);
  }
}

/// [word] with [letter] picked out in coral, on one line, shrunk to fit rather than broken.
class _Example extends StatelessWidget {
  const _Example({required this.word, required this.letter});

  final String word;
  final String letter;

  @override
  Widget build(BuildContext context) {
    final c = KiyoColors.of(context);
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text.rich(
        TextSpan(
          style: sinhalaStyle(c, 38),
          children: [
            for (final (part, marked) in letterRuns(word, letter))
              TextSpan(
                text: part,
                style: marked ? TextStyle(color: c.coral.ink, fontWeight: FontWeight.w800) : null,
              ),
          ],
        ),
        maxLines: 1,
      ),
    );
  }
}

/// [word] cut into runs, each marked when it shows [letter]: the whole letters (with their signs) where [letter]
/// appears, or, for a sign written on its carrier ka, wherever the sign sits. Nothing is marked when neither does.
List<(String, bool)> letterRuns(String word, String letter) {
  // Where each whole letter ends, in code units, so a mark never splits a letter from its signs.
  final ends = [0];
  for (final cluster in word.characters) {
    ends.add(ends.last + cluster.length);
  }
  final marked = List.filled(word.length, false);
  bool mark(String part) {
    var found = false;
    for (var at = word.indexOf(part); part.isNotEmpty && at >= 0; at = word.indexOf(part, at + 1)) {
      found = true;
      final start = ends.lastWhere((end) => end <= at);
      final end = ends.firstWhere((end) => end >= at + part.length);
      marked.fillRange(start, end, true);
    }
    return found;
  }

  if (!mark(letter) && letter.length > 1) mark(letter.substring(1));
  final runs = <(String, bool)>[];
  var from = 0;
  for (var i = 1; i <= word.length; i++) {
    if (i == word.length || marked[i] != marked[from]) {
      runs.add((word.substring(from, i), marked[from]));
      from = i;
    }
  }
  return runs;
}
