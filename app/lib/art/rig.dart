import 'dart:ui';

import 'package:equatable/equatable.dart';

/// A character's drawing parts. Every character has the same parts, one SVG
/// each in its folder, all drawn on one shared artboard ([Rig.artboard]), so
/// parts line up without offsets and pivots are plain artboard points.
enum Part {
  hairBack('hair_back'),
  torso('torso'),
  armLeft('arm_left'),
  armRight('arm_right'),
  head('head'),
  eyesOpen('eyes_open'),
  eyesClosed('eyes_closed'),
  browLeft('brow_left'),
  browRight('brow_right'),
  mouthClosed('mouth_closed'),
  mouthSmall('mouth_small'),
  mouthOpen('mouth_open'),
  mouthWide('mouth_wide'),
  hairFront('hair_front');

  const Part(this.file);

  /// The part's file name in the character's folder, without `.svg`.
  final String file;
}

/// Where one character's parts turn and sit, in artboard units. With a folder
/// of parts, this is all that makes a character.
class Rig extends Equatable {
  const Rig({
    required this.base,
    required this.neck,
    required this.shoulderLeft,
    required this.shoulderRight,
    required this.eyeLine,
    required this.browLeft,
    required this.browRight,
    required this.mouth,
    required this.chest,
    required this.headCenter,
    required this.shadow,
    this.armRest = 0.09,
  });

  /// The artboard every part of every character is drawn on.
  static const artboard = Size(400, 520);

  /// Where the feet meet the ground: the body squashes and leans about it and
  /// its shadow sits under it.
  final Offset base;

  /// The head tilts about the neck.
  final Offset neck;
  final Offset shoulderLeft;
  final Offset shoulderRight;

  /// The height of the eyes' centres: blinks squash and happy eyes flip about it.
  final double eyeLine;
  final Offset browLeft;
  final Offset browRight;

  /// Mouth shapes scale, and the frown flips, about this point.
  final Offset mouth;

  /// Confetti bursts from the chest; sparkles ring the head's centre.
  final Offset chest;
  final Offset headCenter;

  /// The ground shadow's size at rest.
  final Size shadow;

  /// Arms hang this far (radians) from the body at rest.
  final double armRest;

  @override
  List<Object> get props => [
    base,
    neck,
    shoulderLeft,
    shoulderRight,
    eyeLine,
    browLeft,
    browRight,
    mouth,
    chest,
    headCenter,
    shadow,
    armRest,
  ];
}

/// The space a character moves in: its artboard plus room above for jumps and
/// raised arms.
abstract final class Stage {
  static const size = Size(400, 600);
  static const artOrigin = Offset(0, 120);
  static double get aspectRatio => size.width / size.height;
}
