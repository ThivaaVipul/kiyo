import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/art/character_art.dart';
import 'package:kiyo/art/character_painter.dart';
import 'package:kiyo/art/character_style.dart';
import 'package:kiyo/art/pose.dart';
import 'package:kiyo/art/rig.dart';

import '../support/art_harness.dart';

/// Records the pictures and shadow a painter draws; ignores transforms.
class _RecordingCanvas implements Canvas {
  final pictures = <Picture>[];
  final ovals = <(Rect, Color)>[];

  @override
  void drawPicture(Picture picture) => pictures.add(picture);

  @override
  void drawOval(Rect rect, Paint paint) => ovals.add((rect, paint.color));

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late CharacterArt art;

  setUpAll(() async => art = await loadArt());

  _RecordingCanvas paint(CharacterPose pose, {CharacterStyle style = CharacterStyle.standard}) {
    final canvas = _RecordingCanvas();
    CharacterPainter(art: art, pose: ValueNotifier(pose), style: style).paint(canvas, Stage.size);
    return canvas;
  }

  test('draws each part once, back to front, with one eye and one mouth part', () {
    expect(paint(CharacterPose.rest).pictures, [
      art[Part.hairBack],
      art[Part.torso],
      art[Part.armLeft],
      art[Part.armRight],
      art[Part.head],
      art[Part.eyesOpen],
      art[Part.browLeft],
      art[Part.browRight],
      art[Part.mouthClosed],
      art[Part.hairFront],
    ]);
    final blink = paint(const CharacterPose(eyeOpen: 0.2, mouth: MouthShape.wide)).pictures;
    expect(blink, containsAllInOrder([art[Part.eyesClosed], art[Part.mouthWide]]));
    expect(blink, isNot(contains(art[Part.eyesOpen])));
  });

  test('the shadow sits under the rig base in the style colour and fades in the air', () {
    const style = CharacterStyle(
      shadow: Color(0x40102030),
      confetti: [Color(0xFF000000)],
      sparkles: [Color(0xFF000000)],
    );
    final rig = art.rig;
    final (rect, color) = paint(CharacterPose.rest, style: style).ovals.single;
    expect(rect.center, rig.base.translate(0, 2));
    expect(rect.size, rig.shadow);
    expect(color.toARGB32(), style.shadow.toARGB32());
    final (airRect, airColor) = paint(const CharacterPose(lift: 60), style: style).ovals.single;
    expect(airRect.width, lessThan(rect.width));
    expect(airColor.a, lessThan(color.a));
  });
}
