import 'package:flutter/material.dart';

import 'package:kiyo/app/theme.dart';
import 'package:kiyo/l10n/app_localizations.dart';
import 'package:kiyo/ui/ledge.dart';
import 'package:kiyo/ui/whole_word_text.dart';

/// The day's reviews, which come before the next lesson: a raised card with a teal node like the path's, how many
/// phrases are due, and the whole card to tap.
class ReviewCard extends StatelessWidget {
  const ReviewCard({super.key, required this.count, required this.onStart});

  final int count;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = KiyoColors.of(context);
    final text = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: '${l10n.homeReview}\n${l10n.homePhrases(count)}',
      excludeSemantics: true,
      child: Ledge(
        border: c.line,
        onTap: onStart,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Row(
            children: [
              SizedBox(
                width: 56,
                height: 56 + _nodeDepth,
                child: Ledge(
                  face: c.teal.face,
                  edge: c.teal.edge,
                  depth: _nodeDepth,
                  circle: true,
                  gloss: true,
                  child: const SizedBox.square(
                    dimension: 56,
                    child: Icon(Icons.replay_rounded, size: 32, color: Colors.white),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    WholeWordText(l10n.homeReview, textAlign: TextAlign.start, style: text.titleLarge!),
                    WholeWordText(
                      l10n.homePhrases(count),
                      textAlign: TextAlign.start,
                      style: text.bodyMedium!.copyWith(fontWeight: FontWeight.w700, color: c.inkSoft),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static const _nodeDepth = 5.0;
}
