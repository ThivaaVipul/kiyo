import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

import 'package:kiyo/art/character_art.dart';
import 'package:kiyo/art/character_style.dart';
import 'package:kiyo/art/pose.dart';
import 'package:kiyo/art/rig.dart';

/// Draws a character's precompiled part pictures in [pose]. Parts move with
/// canvas transforms only; pictures are never re-recorded.
class CharacterPainter extends CustomPainter {
  CharacterPainter({required this.art, required this.pose, this.style = CharacterStyle.standard})
    : super(repaint: pose);

  final CharacterArt art;
  final ValueListenable<CharacterPose> pose;
  final CharacterStyle style;

  final Paint _shadow = Paint();

  @override
  void paint(Canvas canvas, Size size) {
    final p = pose.value;
    final rig = art.rig;
    canvas.save();
    canvas.scale(size.width / Stage.size.width);
    canvas.translate(Stage.artOrigin.dx, Stage.artOrigin.dy);
    _paintShadow(canvas, rig, p);

    // Whole body: lift, then lean and squash about the base.
    canvas.save();
    canvas.translate(0, -p.lift);
    _about(canvas, rig.base, () {
      canvas.rotate(p.lean);
      canvas.scale(p.scaleX, p.scaleY);
    });

    canvas.save();
    _headTransform(canvas, rig, p);
    canvas.drawPicture(art[Part.hairBack]);
    canvas.restore();

    canvas.drawPicture(art[Part.torso]);
    _paintArm(canvas, Part.armLeft, rig.shoulderLeft, rig.armRest + p.armLeft);
    _paintArm(canvas, Part.armRight, rig.shoulderRight, -(rig.armRest + p.armRight));

    canvas.save();
    _headTransform(canvas, rig, p);
    canvas.drawPicture(art[Part.head]);
    canvas.save();
    canvas.translate(p.faceShift.dx, p.faceShift.dy);
    _paintEyes(canvas, rig, p);
    _paintBrow(canvas, Part.browLeft, rig.browLeft, -p.browTilt, p.browRaise);
    _paintBrow(canvas, Part.browRight, rig.browRight, p.browTilt, p.browRaise);
    _paintMouth(canvas, rig, p);
    canvas.restore();
    // The fringe moves half as far as the face, which sells the nod.
    canvas.translate(p.faceShift.dx * 0.5, p.faceShift.dy * 0.5);
    canvas.drawPicture(art[Part.hairFront]);
    canvas.restore();

    canvas.restore();
    canvas.restore();
  }

  void _paintShadow(Canvas canvas, Rig rig, CharacterPose p) {
    // Shrinks and fades as the character leaves the ground.
    final k = (1 - p.lift / 150).clamp(0.45, 1.0);
    _shadow.color = style.shadow.withValues(alpha: style.shadow.a * k);
    canvas.drawOval(
      Rect.fromCenter(
        center: rig.base.translate(0, 2),
        width: rig.shadow.width * k * p.scaleX,
        height: rig.shadow.height * k,
      ),
      _shadow,
    );
  }

  void _headTransform(Canvas canvas, Rig rig, CharacterPose p) {
    canvas.translate(p.headShift.dx, p.headShift.dy);
    _about(canvas, rig.neck, () => canvas.rotate(p.headTilt));
  }

  void _paintArm(Canvas canvas, Part part, Offset shoulder, double angle) {
    canvas.save();
    _about(canvas, shoulder, () => canvas.rotate(angle));
    canvas.drawPicture(art[part]);
    canvas.restore();
  }

  void _paintEyes(Canvas canvas, Rig rig, CharacterPose p) {
    canvas.save();
    canvas.translate(p.gaze.dx, p.gaze.dy);
    final eyeLine = Offset(0, rig.eyeLine);
    switch (p.eyes) {
      case EyeShape.open when p.eyeOpen > 0.3:
        // Blinks squash the open eyes before the closed lids take over.
        _about(canvas, eyeLine, () => canvas.scale(1, p.eyeOpen));
        canvas.drawPicture(art[Part.eyesOpen]);
      case EyeShape.open || EyeShape.closed:
        canvas.drawPicture(art[Part.eyesClosed]);
      case EyeShape.happy:
        // The closed lids flipped upward read as smiling eyes.
        _about(canvas, eyeLine, () => canvas.scale(1, -1));
        canvas.drawPicture(art[Part.eyesClosed]);
    }
    canvas.restore();
  }

  void _paintBrow(Canvas canvas, Part part, Offset pivot, double angle, double raise) {
    canvas.save();
    canvas.translate(0, -raise);
    _about(canvas, pivot, () => canvas.rotate(angle));
    canvas.drawPicture(art[part]);
    canvas.restore();
  }

  void _paintMouth(Canvas canvas, Rig rig, CharacterPose p) {
    final (part, flip) = switch (p.mouth) {
      MouthShape.closed => (Part.mouthClosed, false),
      MouthShape.small => (Part.mouthSmall, false),
      MouthShape.open => (Part.mouthOpen, false),
      MouthShape.wide => (Part.mouthWide, false),
      // The closed smile turned over is the frown.
      MouthShape.frown => (Part.mouthClosed, true),
    };
    canvas.save();
    _about(canvas, rig.mouth, () => canvas.scale(p.mouthScale, flip ? -p.mouthScale : p.mouthScale));
    canvas.drawPicture(art[part]);
    canvas.restore();
  }

  static void _about(Canvas canvas, Offset pivot, VoidCallback transform) {
    canvas.translate(pivot.dx, pivot.dy);
    transform();
    canvas.translate(-pivot.dx, -pivot.dy);
  }

  @override
  bool shouldRepaint(CharacterPainter oldDelegate) =>
      oldDelegate.art != art || oldDelegate.pose != pose || oldDelegate.style != style;
}
