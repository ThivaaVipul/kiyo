import 'dart:ui';

import 'package:kiyo/art/rig.dart';

/// Every drawn character's rig, by the character ids of content/cast.yaml. A
/// new character is its parts in `assets/art/<id>/` (a folder in the pubspec)
/// plus its rig here.
const castRigs = <String, Rig>{
  'kavya': _student,
  // The two students share one build, so they stand and move alike.
  'nuwan': _student,
  // Broader, with a longer face; his mouth sits lower, under the moustache.
  'sunil': Rig(
    base: Offset(200, 468),
    neck: Offset(200, 290),
    shoulderLeft: Offset(123, 336),
    shoulderRight: Offset(277, 336),
    eyeLine: 200,
    browLeft: Offset(159, 160),
    browRight: Offset(241, 160),
    mouth: Offset(200, 258),
    chest: Offset(200, 336),
    headCenter: Offset(200, 192),
    shadow: Size(252, 26),
  ),
};

const _student = Rig(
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
);
