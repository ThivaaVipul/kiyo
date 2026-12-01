import 'dart:ui';

import 'package:equatable/equatable.dart';

enum EyeShape { open, closed, happy }

/// The first four are a mouth track's digits 0 to 3, in order.
enum MouthShape { closed, small, open, wide, frown }

/// One frame of a character: how far each part is moved from the rest pose,
/// in artboard units and radians.
class CharacterPose extends Equatable {
  const CharacterPose({
    this.lift = 0,
    this.scaleX = 1,
    this.scaleY = 1,
    this.lean = 0,
    this.headTilt = 0,
    this.headShift = Offset.zero,
    this.faceShift = Offset.zero,
    this.armLeft = 0,
    this.armRight = 0,
    this.eyes = EyeShape.open,
    this.eyeOpen = 1,
    this.gaze = Offset.zero,
    this.browRaise = 0,
    this.browTilt = 0,
    this.mouth = MouthShape.closed,
    this.mouthScale = 1,
  });

  static const rest = CharacterPose();

  /// Whole body: jump height, squash and stretch about the base, lean.
  final double lift;
  final double scaleX;
  final double scaleY;
  final double lean;

  /// Head roll about the neck, head move, and the face's extra move that
  /// fakes a nod (features shift more than the outline).
  final double headTilt;
  final Offset headShift;
  final Offset faceShift;

  /// Arm swing; positive raises the arm outward, for either side.
  final double armLeft;
  final double armRight;

  final EyeShape eyes;

  /// 1 open, smaller while blinking or drowsy.
  final double eyeOpen;
  final Offset gaze;

  /// Positive raises the brows; positive tilt lifts their inner ends (sad).
  final double browRaise;
  final double browTilt;

  final MouthShape mouth;
  final double mouthScale;

  CharacterPose copyWith({
    double? lift,
    double? scaleX,
    double? scaleY,
    double? lean,
    double? headTilt,
    Offset? headShift,
    Offset? faceShift,
    double? armLeft,
    double? armRight,
    EyeShape? eyes,
    double? eyeOpen,
    Offset? gaze,
    double? browRaise,
    double? browTilt,
    MouthShape? mouth,
    double? mouthScale,
  }) {
    return CharacterPose(
      lift: lift ?? this.lift,
      scaleX: scaleX ?? this.scaleX,
      scaleY: scaleY ?? this.scaleY,
      lean: lean ?? this.lean,
      headTilt: headTilt ?? this.headTilt,
      headShift: headShift ?? this.headShift,
      faceShift: faceShift ?? this.faceShift,
      armLeft: armLeft ?? this.armLeft,
      armRight: armRight ?? this.armRight,
      eyes: eyes ?? this.eyes,
      eyeOpen: eyeOpen ?? this.eyeOpen,
      gaze: gaze ?? this.gaze,
      browRaise: browRaise ?? this.browRaise,
      browTilt: browTilt ?? this.browTilt,
      mouth: mouth ?? this.mouth,
      mouthScale: mouthScale ?? this.mouthScale,
    );
  }

  /// Blends two poses. Numbers are interpolated (t may overshoot for a pop);
  /// eye and mouth shapes switch halfway.
  static CharacterPose lerp(CharacterPose a, CharacterPose b, double t) {
    double n(double x, double y) => x + (y - x) * t;
    Offset o(Offset x, Offset y) => x + (y - x) * t;
    final late = t >= 0.5;
    return CharacterPose(
      lift: n(a.lift, b.lift),
      scaleX: n(a.scaleX, b.scaleX),
      scaleY: n(a.scaleY, b.scaleY),
      lean: n(a.lean, b.lean),
      headTilt: n(a.headTilt, b.headTilt),
      headShift: o(a.headShift, b.headShift),
      faceShift: o(a.faceShift, b.faceShift),
      armLeft: n(a.armLeft, b.armLeft),
      armRight: n(a.armRight, b.armRight),
      eyes: late ? b.eyes : a.eyes,
      eyeOpen: n(a.eyeOpen, b.eyeOpen),
      gaze: o(a.gaze, b.gaze),
      browRaise: n(a.browRaise, b.browRaise),
      browTilt: n(a.browTilt, b.browTilt),
      mouth: late ? b.mouth : a.mouth,
      mouthScale: n(a.mouthScale, b.mouthScale),
    );
  }

  @override
  List<Object> get props => [
    lift,
    scaleX,
    scaleY,
    lean,
    headTilt,
    headShift,
    faceShift,
    armLeft,
    armRight,
    eyes,
    eyeOpen,
    gaze,
    browRaise,
    browTilt,
    mouth,
    mouthScale,
  ];
}
