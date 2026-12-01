import 'package:flutter/widgets.dart';

import 'package:kiyo/art/character_art.dart';
import 'package:kiyo/art/character_painter.dart';
import 'package:kiyo/art/pose.dart';
import 'package:kiyo/art/scene.dart';

import 'art_harness.dart';

/// Who talks with the learner in each scene's previews and goldens.
const scenePartners = {
  'campus-gate': 'nuwan',
  'classroom': 'nuwan',
  'shop': 'sunil',
  'bus-stop': 'nuwan',
  'street': 'nuwan',
  'canteen': 'sunil',
};

/// The learner listening, turned a little toward the speaker.
const listening = CharacterPose(headTilt: 0.05, gaze: Offset(5, 0), browRaise: 2);

/// The partner talking, a hand out toward the learner.
const talking = CharacterPose(headTilt: -0.05, gaze: Offset(-5, 0), mouth: MouthShape.open, browRaise: 4, armLeft: 0.5);

/// A character held in [pose] on [mark] of a scene's slot. A still painter,
/// not the ticking character, so frames are the same on every run.
Widget standOn(CharacterArt art, Offset mark, CharacterPose pose) => Positioned.fromRect(
  rect: SceneStage.place(art.rig, mark),
  child: CustomPaint(
    painter: CharacterPainter(art: art, pose: ValueNotifier(pose)),
  ),
);

/// The scene [id] with [cast] in its slot, captured under [captureKey]; still
/// unless [motion], so the sky holds its first frame.
Widget sceneFrame(String id, {List<Widget> cast = const [], bool motion = false}) => RepaintBoundary(
  key: captureKey,
  child: MediaQuery(
    data: MediaQueryData(disableAnimations: !motion),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: SceneView(
        id: id,
        child: Stack(children: cast),
      ),
    ),
  ),
);
