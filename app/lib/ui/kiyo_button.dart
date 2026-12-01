import 'package:flutter/material.dart';

import 'package:kiyo/app/theme.dart';
import 'package:kiyo/ui/ledge.dart';
import 'package:kiyo/ui/whole_word_text.dart';

enum KiyoButtonTone {
  /// Actions and progress: continue, check.
  teal,

  /// The current lesson's start, and continuing after a wrong answer.
  coral,

  /// A quiet second choice.
  plain,
}

/// The main call to action: a wide face on a ledge that sinks when pressed
/// and springs back. Without [onPressed] it lies flat and greyed.
class KiyoButton extends StatelessWidget {
  const KiyoButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.tone = KiyoButtonTone.teal,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final KiyoButtonTone tone;

  /// Fill the width; otherwise hug the label.
  final bool expand;

  static const depth = 6.0;
  static const minHeight = 56.0;

  @override
  Widget build(BuildContext context) {
    final c = KiyoColors.of(context);
    final enabled = onPressed != null;
    final (face, edge, ink, border) = switch (tone) {
      _ when !enabled => (c.sunken, c.ledge, c.muted, null),
      KiyoButtonTone.teal => (c.teal.face, c.teal.edge, Colors.white, null),
      KiyoButtonTone.coral => (c.coral.face, c.coral.edge, Colors.white, null),
      KiyoButtonTone.plain => (c.surface, c.ledge, c.teal.ink, c.line),
    };
    // Large and heavy, so white on the deeper teal and coral keeps its contrast.
    final style = Theme.of(
      context,
    ).textTheme.titleLarge!.copyWith(fontSize: 20, fontWeight: FontWeight.w800, color: ink);
    return Semantics(
      button: true,
      enabled: enabled,
      child: Ledge(
        face: face,
        edge: edge,
        border: border,
        depth: depth,
        gloss: enabled && tone != KiyoButtonTone.plain,
        shadow: enabled,
        onTap: onPressed,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: minHeight, minWidth: expand ? double.infinity : minHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Center(
              widthFactor: expand ? null : 1,
              heightFactor: 1,
              child: WholeWordText(label, style: style),
            ),
          ),
        ),
      ),
    );
  }
}
