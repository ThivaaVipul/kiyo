import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/art/character_art.dart';

const pixelRatio = 2.0;
const fps = 30;

/// The backdrop key frames are drawn on.
const backdrop = Color(0xFFEAF2FF);

/// Wraps whatever a test captures.
const captureKey = ValueKey('capture');

/// A real clip's packed mouth track (the M0 sample clip), kept here so key
/// frames don't move when the lessons are voiced again.
const sampleMouth = '00000000000003333333111111113332222333333333332211100000000000000000';

Future<CharacterArt> loadArt([String id = 'kavya']) => CharacterArt.load(id);

/// Sizes the test view like a phone screen of [size] logical pixels at 2x.
void usePhone(WidgetTester tester, Size size) {
  tester.view.physicalSize = size * pixelRatio;
  tester.view.devicePixelRatio = pixelRatio;
  addTearDown(tester.view.reset);
}

/// The time of frame [i] on a 30 fps clock, rounded to whole microseconds.
Duration frameTime(int i) => Duration(microseconds: i * Duration.microsecondsPerSecond ~/ fps);
