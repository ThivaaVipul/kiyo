// Renders each character's art board and every motion frame by frame into
// test_preview/out/, for checking by eye. Not part of the test suite. From app/:
//   flutter test test_preview/render_frames.dart [--dart-define=CHARACTER=kavya] [--dart-define=CLIP=f2/hello.ayubowan]
//   bash test_preview/make_previews.sh
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/art/cast.dart';
import 'package:kiyo/art/character.dart';
import 'package:kiyo/art/character_art.dart';
import 'package:kiyo/art/character_painter.dart';
import 'package:kiyo/art/motions.dart';
import 'package:kiyo/art/mouth_track.dart';
import 'package:kiyo/art/pose.dart';

import '../test/support/art_harness.dart';

const _out = 'test_preview/out';
const _character = String.fromEnvironment('CHARACTER', defaultValue: 'kavya');

/// The lesson clip the talk preview lip-syncs to, as `<voice>/<phrase id>`.
const _clip = String.fromEnvironment('CLIP', defaultValue: 'f2/hello.ayubowan');

/// A common phone: 390 x 844 logical pixels (at 2x, see [usePhone]).
const _phone = Size(390, 844);

/// The packed mouth track of [_clip], looked up in the bundled lessons.
MouthTrack _lessonTrack() {
  final [voice, phraseId] = _clip.split('/');
  for (final file in Directory('assets/content/lessons').listSync().whereType<File>()) {
    final lesson = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    for (final phrase in (lesson['phrases'] as List<dynamic>).cast<Map<String, dynamic>>()) {
      if (phrase['id'] != phraseId) continue;
      final clip = (phrase['clips'] as Map<String, dynamic>)[voice] as Map<String, dynamic>;
      return MouthTrack.fromDigits(clip['mouth'] as String);
    }
  }
  throw StateError('no clip $_clip in the lessons');
}

/// Writes what [captureKey] wraps to [path] as a PNG.
Future<void> _savePng(WidgetTester tester, String path) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(captureKey));
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: pixelRatio);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final file = File(path)..parent.createSync(recursive: true);
    await file.writeAsBytes(data!.buffer.asUint8List());
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late CharacterArt art;
  late MouthTrack clip;

  setUpAll(() async {
    art = await loadArt(_character);
    clip = _lessonTrack();
  });

  /// Shows the character idle on a phone screen, switches to the action in
  /// [cues] at each listed frame, and writes [frames] frames at 30 fps to
  /// out/[name]/.
  Future<void> record(
    WidgetTester tester,
    String name, {
    Map<int, CharacterAction> cues = const {},
    bool still = false,
    int frames = 90,
  }) async {
    usePhone(tester, _phone);
    var action = CharacterAction.idle;
    var cue = 0;
    // Stands in for the player: the clip starts on the talk's first frame.
    Duration? talkStart;
    Duration talkPosition() {
      final now = SchedulerBinding.instance.currentFrameTimeStamp;
      return now - (talkStart ??= now);
    }

    Widget build() => RepaintBoundary(
      key: captureKey,
      child: MediaQuery(
        data: MediaQueryData(disableAnimations: still),
        child: ColoredBox(
          color: backdrop,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: KiyoCharacter(art: art, action: action, cue: cue, mouthTrack: clip, talkPosition: talkPosition),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pumpWidget(build());
    final dir = Directory('$_out/$name');
    if (dir.existsSync()) dir.deleteSync(recursive: true);
    var elapsed = Duration.zero;
    for (var i = 0; i < frames; i++) {
      if (cues[i] case final next?) {
        action = next;
        cue++;
        talkStart = null;
        // Builds the change; the motion's first frame is the next one.
        await tester.pumpWidget(build());
      }
      final target = frameTime(i + 1);
      await tester.pump(target - elapsed);
      elapsed = target;
      await _savePng(tester, '${dir.path}/frame_${'$i'.padLeft(3, '0')}.png');
    }
  }

  testWidgets('art boards', (tester) async {
    const cell = Size(200, 300);
    final poses = <CharacterPose>[
      CharacterPose.rest,
      const CharacterPose(eyeOpen: 0.5, mouth: MouthShape.small),
      const CharacterPose(eyes: EyeShape.closed, mouth: MouthShape.open),
      const CharacterPose(mouth: MouthShape.wide, browRaise: 3),
      happyFace(CharacterPose.rest),
      sadFace(CharacterPose.rest),
      cheerPose(CharacterPose.rest, const Duration(milliseconds: 440)),
      cheerPose(CharacterPose.rest, const Duration(milliseconds: 766)),
    ];
    usePhone(tester, Size(cell.width * 4, cell.height * 2));
    for (final id in castRigs.keys) {
      final art = await tester.runAsync(() => loadArt(id));
      await tester.pumpWidget(
        RepaintBoundary(
          key: captureKey,
          child: ColoredBox(
            color: backdrop,
            child: Wrap(
              textDirection: TextDirection.ltr,
              children: [
                for (final pose in poses)
                  SizedBox.fromSize(
                    size: cell,
                    child: CustomPaint(
                      painter: CharacterPainter(art: art!, pose: ValueNotifier(pose)),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
      await _savePng(tester, '$_out/art_board_$id.png');
    }
  });

  testWidgets('idle', (t) => record(t, 'idle'));
  testWidgets('talk, lesson clip', (t) async {
    await record(t, 'talk', cues: {0: CharacterAction.talk}, frames: clip.shapes.length + 15);
    // make_previews.sh lays the clip's sound under the frames.
    File('$_out/talk/clip.txt').writeAsStringSync('assets/audio/$_clip.ogg\n');
  });
  testWidgets('cheer', (t) => record(t, 'cheer', cues: {0: CharacterAction.cheer}));
  testWidgets('happy', (t) => record(t, 'happy', cues: {0: CharacterAction.happy}));
  testWidgets('sad', (t) => record(t, 'sad', cues: {0: CharacterAction.sad}));
  testWidgets(
    'reduced motion: every action holds a still pose',
    (t) => record(
      t,
      'reduced',
      still: true,
      cues: {18: CharacterAction.cheer, 36: CharacterAction.happy, 54: CharacterAction.sad, 72: CharacterAction.talk},
    ),
  );
}
