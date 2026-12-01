// Key frames of every motion as goldens, so later changes can't break the art
// unnoticed. They render a little differently on each OS, so CI skips the
// golden tag and they run locally. Refresh on purpose with:
//   flutter test --update-goldens test/art/golden_test.dart
@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/app/motion.dart';
import 'package:kiyo/art/cast.dart';
import 'package:kiyo/art/character.dart';
import 'package:kiyo/art/character_art.dart';
import 'package:kiyo/art/motions.dart';
import 'package:kiyo/art/mouth_track.dart';

import '../support/art_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final arts = <String, CharacterArt>{};
  final clip = MouthTrack.fromDigits(sampleMouth);

  setUpAll(() async {
    for (final id in castRigs.keys) {
      arts[id] = await loadArt(id);
    }
  });

  /// Renders [who] doing [action] [at] its start and compares it with
  /// goldens/[name].png.
  Future<void> keyFrame(
    WidgetTester tester,
    String name,
    CharacterAction action,
    Duration at, {
    bool still = false,
    String who = 'kavya',
  }) async {
    usePhone(tester, const Size(390, 585));
    var position = Duration.zero;
    Widget build(CharacterAction action, int cue) => RepaintBoundary(
      key: captureKey,
      child: MediaQuery(
        data: MediaQueryData(disableAnimations: still),
        child: ColoredBox(
          color: backdrop,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: KiyoCharacter(
              art: arts[who]!,
              action: action,
              cue: cue,
              mouthTrack: clip,
              talkPosition: () => position,
            ),
          ),
        ),
      ),
    );

    await tester.pumpWidget(build(CharacterAction.idle, 0));
    await tester.pumpWidget(build(action, 1));
    // The motion starts on this tick, then jumps straight to [at]; poses are
    // pure functions of time, so no frames in between are needed.
    await tester.pump(const Duration(milliseconds: 16));
    position = at;
    await tester.pump(at);
    await tester.pump();
    await expectLater(find.byKey(captureKey), matchesGoldenFile('goldens/$name.png'));
  }

  testWidgets('idle at rest', (t) => keyFrame(t, 'idle_rest', CharacterAction.idle, Duration.zero));
  testWidgets('idle mid-blink', (t) {
    // Idle runs on the character's clock, which started 16 ms earlier.
    final shut = Motion.firstBlink + Motion.blink * 0.4 - const Duration(milliseconds: 16);
    return keyFrame(t, 'idle_blink', CharacterAction.idle, shut);
  });
  testWidgets(
    'talk, wide on a stressed syllable',
    (t) => keyFrame(t, 'talk_wide', CharacterAction.talk, const Duration(milliseconds: 470)),
  );
  testWidgets(
    'talk, small mouth',
    (t) => keyFrame(t, 'talk_small', CharacterAction.talk, const Duration(milliseconds: 850)),
  );
  testWidgets(
    'cheer crouch',
    (t) => keyFrame(t, 'cheer_crouch', CharacterAction.cheer, const Duration(milliseconds: 170)),
  );
  testWidgets('cheer apex', (t) => keyFrame(t, 'cheer_apex', CharacterAction.cheer, const Duration(milliseconds: 440)));
  testWidgets(
    'cheer landing squash',
    (t) => keyFrame(t, 'cheer_landing', CharacterAction.cheer, const Duration(milliseconds: 770)),
  );
  testWidgets(
    'happy hold',
    (t) => keyFrame(t, 'happy_hold', CharacterAction.happy, const Duration(milliseconds: 1000)),
  );
  testWidgets('sad hold', (t) => keyFrame(t, 'sad_hold', CharacterAction.sad, const Duration(milliseconds: 1200)));
  testWidgets(
    'reduced motion, sad',
    (t) => keyFrame(t, 'still_sad', CharacterAction.sad, const Duration(milliseconds: 1200), still: true),
  );

  // The rest of the cast in the key poses; Kavya's are above.
  const poses = <String, (CharacterAction, Duration)>{
    'idle': (CharacterAction.idle, Duration.zero),
    // An open mouth on the sample track, between small and wide.
    'talk': (CharacterAction.talk, Duration(milliseconds: 1050)),
    'cheer_apex': (CharacterAction.cheer, Duration(milliseconds: 440)),
    'happy': (CharacterAction.happy, Duration(milliseconds: 1000)),
    'sad': (CharacterAction.sad, Duration(milliseconds: 1200)),
  };
  for (final who in castRigs.keys.where((id) => id != 'kavya')) {
    group(who, () {
      for (final MapEntry(key: name, value: (action, at)) in poses.entries) {
        testWidgets(name, (t) => keyFrame(t, 'cast/${who}_$name', action, at, who: who));
      }
    });
  }
}
