import 'dart:ui';

import 'package:equatable/equatable.dart';

/// Every colour the character code paints itself; the characters' own colours
/// live in their SVG parts. A new look changes these values and the parts,
/// never the painters.
class CharacterStyle extends Equatable {
  const CharacterStyle({required this.shadow, required this.confetti, required this.sparkles});

  /// Kiyo's look ("Bright and bouncy"): teal, mango and coral on cream, with
  /// soft warm shadows.
  static const standard = CharacterStyle(
    shadow: Color(0x2A5A3A1A),
    confetti: [
      Color(0xFF14A89A), // teal
      Color(0xFFFFB020), // mango
      Color(0xFFFF6B57), // coral
      Color(0xFFC4ECE5), // pale teal
      Color(0xFFFFE08A), // pale mango
      Color(0xFFFF9A8A), // pale coral
    ],
    // Mango twice: rewards are mango, so most sparkles are.
    sparkles: [Color(0xFFFFB020), Color(0xFF14A89A), Color(0xFFFFB020), Color(0xFFFF6B57)],
  );

  /// The ground shadow at rest; it fades as the character leaves the ground.
  final Color shadow;

  /// Celebration confetti; each piece takes one at random.
  final List<Color> confetti;

  /// The sparkles around the head at a celebration.
  final List<Color> sparkles;

  @override
  List<Object> get props => [shadow, confetti, sparkles];
}
