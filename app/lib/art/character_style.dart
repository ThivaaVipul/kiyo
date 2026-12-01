import 'dart:ui';

import 'package:equatable/equatable.dart';

/// Every colour the character code paints itself; the characters' own colours
/// live in their SVG parts. A new look changes these values and the parts,
/// never the painters.
class CharacterStyle extends Equatable {
  const CharacterStyle({required this.shadow, required this.confetti, required this.sparkles});

  /// The M0 sample's colours, until the look pass picks Kiyo's.
  static const standard = CharacterStyle(
    shadow: Color(0x241B2540),
    confetti: [
      Color(0xFFFF6B5B), // coral
      Color(0xFFFFC53D), // sunflower
      Color(0xFF1FB39E), // teal
      Color(0xFF4C9BFF), // sky
      Color(0xFF8C6CF2), // violet
      Color(0xFFFF8FB8), // pink
    ],
    sparkles: [Color(0xFFFFB81F), Color(0xFF1FB39E), Color(0xFFFF6B5B)],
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
