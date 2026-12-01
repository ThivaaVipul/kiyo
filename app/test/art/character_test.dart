import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/app/motion.dart';
import 'package:kiyo/art/character.dart';
import 'package:kiyo/art/character_art.dart';
import 'package:kiyo/art/character_painter.dart';
import 'package:kiyo/art/character_style.dart';
import 'package:kiyo/art/motions.dart';
import 'package:kiyo/art/mouth_track.dart';
import 'package:kiyo/art/particles.dart';
import 'package:kiyo/art/pose.dart';

import '../support/art_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late CharacterArt art;

  setUpAll(() async => art = await loadArt());

  Widget stage({
    CharacterAction action = CharacterAction.idle,
    int cue = 0,
    bool still = false,
    MouthTrack? track,
    PositionReader? position,
    CharacterStyle style = CharacterStyle.standard,
  }) {
    return MediaQuery(
      data: MediaQueryData(disableAnimations: still),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox(
            width: 300,
            child: KiyoCharacter(
              art: art,
              action: action,
              cue: cue,
              mouthTrack: track,
              talkPosition: position,
              style: style,
            ),
          ),
        ),
      ),
    );
  }

  CharacterPainter painter(WidgetTester tester) {
    final paint = tester.widget<CustomPaint>(
      find.descendant(of: find.byKey(const ValueKey('body')), matching: find.byType(CustomPaint)),
    );
    return paint.painter! as CharacterPainter;
  }

  CharacterPose pose(WidgetTester tester) => painter(tester).pose.value;

  Finder burstLayers() => find.byWidgetPredicate((w) => w is CustomPaint && w.painter is BurstPainter);

  testWidgets('every part loads and the body sits behind a repaint boundary', (tester) async {
    await tester.pumpWidget(stage());
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.ancestor(of: find.byType(CustomPaint).first, matching: find.byType(RepaintBoundary)), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('talk shows the packed track at the reported position, long wide holds relaxed', (tester) async {
    final track = MouthTrack.fromDigits('0123333333210');
    var position = Duration.zero;
    await tester.pumpWidget(stage(track: track, position: () => position));
    await tester.pumpWidget(stage(action: CharacterAction.talk, track: track, position: () => position));
    final shown = <MouthShape>[];
    for (var frame = 0; frame < track.shapes.length; frame++) {
      position = frameTime(frame);
      await tester.pump(const Duration(milliseconds: 33));
      // Skip the short blend from the previous pose.
      if (frame < 2) continue;
      final expected = MouthShape.values[track.relaxed().shapeAt(position + Motion.mouthLead)];
      expect(pose(tester).mouth, expected, reason: 'frame $frame');
      shown.add(pose(tester).mouth);
    }
    // The wide hold opens wide, relaxes to open, then pulses wide again.
    expect(shown, containsAllInOrder([MouthShape.wide, MouthShape.open, MouthShape.wide, MouthShape.open]));
  });

  testWidgets('cheer adds particle layers only while pieces fly', (tester) async {
    await tester.pumpWidget(stage());
    await tester.pumpWidget(stage(action: CharacterAction.cheer, cue: 1));
    await tester.pump(const Duration(milliseconds: 16));
    expect(burstLayers(), findsNothing, reason: 'fires at take-off');
    await tester.pump(Motion.burstDelay + const Duration(milliseconds: 100));
    await tester.pump();
    expect(burstLayers(), findsNWidgets(2));
    expect(pose(tester).lift, greaterThan(0));
    await tester.pump(Motion.burstLife + const Duration(milliseconds: 200));
    await tester.pump();
    expect(burstLayers(), findsNothing);
  });

  testWidgets('reduced motion: still pose, no ticker, no particles', (tester) async {
    await tester.pumpWidget(stage(still: true));
    await tester.pumpWidget(stage(action: CharacterAction.cheer, cue: 1, still: true));
    final first = pose(tester);
    expect(first.eyes, EyeShape.happy);
    expect(first.lift, 0);
    expect(tester.binding.transientCallbackCount, 0);
    await tester.pump(const Duration(milliseconds: 500));
    expect(identical(pose(tester), first), isTrue);
    expect(burstLayers(), findsNothing);

    await tester.pumpWidget(stage(action: CharacterAction.sad, cue: 2, still: true));
    expect(pose(tester).mouth, MouthShape.frown);
  });

  testWidgets('turning reduced motion off starts the motion again', (tester) async {
    await tester.pumpWidget(stage(still: true));
    expect(tester.binding.transientCallbackCount, 0);
    await tester.pumpWidget(stage());
    expect(tester.binding.transientCallbackCount, greaterThan(0));
  });

  testWidgets('paints in the style it is given', (tester) async {
    const style = CharacterStyle(
      shadow: Color(0x33000000),
      confetti: [Color(0xFF112233)],
      sparkles: [Color(0xFF445566)],
    );
    await tester.pumpWidget(stage(style: style));
    expect(painter(tester).style, style);
  });
}
