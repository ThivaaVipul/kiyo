// Renders every scene with its cast on the marks into test_preview/out/scenes/,
// for checking by eye. Not part of the test suite. From app/:
//   flutter test test_preview/render_scenes.dart [--dart-define=SCENE=shop]
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/art/cast.dart';
import 'package:kiyo/art/character_art.dart';
import 'package:kiyo/art/scene.dart';

import '../test/support/art_harness.dart';
import '../test/support/scene_harness.dart';

const _out = 'test_preview/out/scenes';

/// Renders only this scene when set.
const _only = String.fromEnvironment('SCENE');

/// Writes what [captureKey] wraps to [path] as a PNG.
Future<void> _savePng(WidgetTester tester, String path, double ratio) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(captureKey));
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: ratio);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final file = File(path)..parent.createSync(recursive: true);
    await file.writeAsBytes(data!.buffer.asUint8List());
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final cast = <String, CharacterArt>{};

  setUpAll(() async {
    for (final id in castRigs.keys) {
      cast[id] = await loadArt(id);
    }
    for (final id in sceneLayers.keys) {
      await SceneArt.load(id);
    }
  });

  List<Widget> castOf(String scene) => [
    standOn(cast['kavya']!, SceneStage.left, listening),
    standOn(cast[scenePartners[scene]]!, SceneStage.right, talking),
  ];

  /// Shows [scene] in a box of [box] and writes it to [name].png.
  Future<void> shot(WidgetTester tester, String scene, Size box, String name, {bool withCast = true}) async {
    tester.view.physicalSize = box;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(sceneFrame(scene, cast: withCast ? castOf(scene) : const []));
    await _savePng(tester, '$_out/$name.png', 2);
  }

  for (final scene in sceneLayers.keys.where((id) => _only.isEmpty || id == _only)) {
    testWidgets('$scene: a phone header, the whole artboard, narrow and tall boxes', (tester) async {
      await shot(tester, scene, const Size(412, 300), scene);
      await shot(tester, scene, SceneStage.size, '${scene}_art', withCast: false);
      await shot(tester, scene, const Size(320, 300), '${scene}_narrow');
      await shot(tester, scene, const Size(372, 398), '${scene}_tall');
    });
  }

  testWidgets('the sky drifts and wraps without a seam', (tester) async {
    tester.view.physicalSize = SceneStage.size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(sceneFrame('campus-gate', motion: true));
    for (var i = 0; i < 4; i++) {
      await _savePng(tester, '$_out/drift_$i.png', 1);
      await tester.pump(const Duration(seconds: 40));
    }
  });
}
