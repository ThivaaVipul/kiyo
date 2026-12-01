import 'dart:ui';

import 'package:kiyo/art/rig.dart';

/// Every drawn character's rig, by the character ids of content/cast.yaml. A
/// new character is its parts in `assets/art/<id>/` (a folder in the pubspec)
/// plus its rig here.
const castRigs = <String, Rig>{
  'kavya': Rig(
    base: Offset(200, 466),
    neck: Offset(200, 284),
    shoulderLeft: Offset(128, 334),
    shoulderRight: Offset(272, 334),
    eyeLine: 204,
    browLeft: Offset(160, 168),
    browRight: Offset(240, 168),
    mouth: Offset(200, 252),
    chest: Offset(200, 330),
    headCenter: Offset(200, 190),
    shadow: Size(236, 24),
  ),
};
