// Every scene with the learner and a partner on their marks, as goldens, so
// later changes to the scenes or the cast can't break them unnoticed. They
// render a little differently on each OS, so CI skips the golden tag and they
// run locally. Refresh on purpose with:
//   flutter test --update-goldens test/art/scene_golden_test.dart
@Tags(['golden'])
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/art/cast.dart';
import 'package:kiyo/art/character_art.dart';
import 'package:kiyo/art/scene.dart';

import '../support/art_harness.dart';
import '../support/scene_harness.dart';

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

  /// Renders [scene] in a phone's dialogue header and compares it with
  /// goldens/scenes/[name].png.
  Future<void> frame(WidgetTester tester, String scene, String name) async {
    usePhone(tester, const Size(412, 300));
    await tester.pumpWidget(
      sceneFrame(
        scene,
        cast: [
          standOn(cast['kavya']!, SceneStage.left, listening),
          standOn(cast[scenePartners[scene] ?? 'nuwan']!, SceneStage.right, talking),
        ],
      ),
    );
    await expectLater(find.byKey(captureKey), matchesGoldenFile('goldens/scenes/$name.png'));
  }

  for (final scene in sceneLayers.keys) {
    testWidgets(scene, (t) => frame(t, scene, scene));
  }
  testWidgets('an id without art', (t) => frame(t, 'nowhere', 'fallback'));
}
