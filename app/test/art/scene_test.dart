import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/art/cast.dart';
import 'package:kiyo/art/rig.dart';
import 'package:kiyo/art/scene.dart';
import 'package:vector_graphics_codec/vector_graphics_codec.dart';

import '../support/art_harness.dart';
import '../support/scene_harness.dart';

/// Counts the drawing operations in a compiled layer, notes its size and
/// each path's bounds.
class _Ops implements VectorGraphicsCodecListener {
  final counts = <String, int>{};
  final bounds = <int, Rect>{};
  Size? size;
  int _path = -1;

  int operator [](String op) => counts[op] ?? 0;

  void _add(String op) => counts.update(op, (n) => n + 1, ifAbsent: () => 1);

  void _point(double x, double y) {
    final b = bounds[_path] ?? Rect.fromLTRB(x, y, x, y);
    bounds[_path] = Rect.fromLTRB(math.min(b.left, x), math.min(b.top, y), math.max(b.right, x), math.max(b.bottom, y));
  }

  @override
  void onSize(double width, double height) => size = Size(width, height);

  @override
  void onPathStart(int id, int fillType) => _path = id;

  @override
  void onPathMoveTo(double x, double y) => _point(x, y);

  @override
  void onPathLineTo(double x, double y) => _point(x, y);

  @override
  void onPathCubicTo(double x1, double y1, double x2, double y2, double x3, double y3) {
    _point(x1, y1);
    _point(x2, y2);
    _point(x3, y3);
  }

  @override
  void onDrawPath(int pathId, int? paintId, int? patternId) => _add('draw');

  @override
  void onDrawVertices(Float32List vertices, Uint16List? indices, int? paintId) => _add('draw');

  @override
  void onSaveLayer(int paintId) => _add('saveLayer');

  @override
  void onClipPath(int pathId) => _add('clip');

  @override
  void onMask() => _add('mask');

  @override
  void onPaintBlur(int paintId, double sigmaX, double sigmaY) => _add('blur');

  @override
  void onDrawText(int textId, int? fillId, int? strokeId, int? patternId) => _add('text');

  @override
  void onDrawImage(int imageId, double x, double y, double width, double height, Float64List? transform) =>
      _add('image');

  @override
  void onPatternStart(int patternId, double x, double y, double width, double height, Float64List transform) =>
      _add('pattern');

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

/// Decodes a layer exactly as the app loads it (the asset transformer's output).
Future<_Ops> _ops(String id, SceneLayer layer) async {
  final ops = _Ops();
  const VectorGraphicsCodec().decode(await rootBundle.load('${SceneArt.folder(id)}/${layer.name}.svg'), ops);
  return ops;
}

/// The RGBA pixels, at 1x, of what [captureKey] wraps.
Future<Uint8List> _frame(WidgetTester tester) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(captureKey));
  final bytes = await tester.runAsync(() async {
    final image = await boundary.toImage();
    final data = await image.toByteData();
    image.dispose();
    return data!;
  });
  return bytes!.buffer.asUint8List();
}

/// The colour at [at] (logical pixels) of what [captureKey] wraps.
Future<Color> _pixel(WidgetTester tester, Offset at) async {
  final bytes = await _frame(tester);
  final width = tester.renderObject<RenderBox>(find.byKey(captureKey)).size.width.round();
  final i = (at.dy.floor() * width + at.dx.floor()) * 4;
  return Color.fromARGB(bytes[i + 3], bytes[i], bytes[i + 1], bytes[i + 2]);
}

/// The plain backdrop's wall.
const _plainWall = Color(0xFFE3F6F3);

/// The compiled layers of the scene [id], read ahead.
Future<Map<String, ByteData>> _bytes(String id) async => {
  for (final layer in sceneLayers[id]!)
    '${SceneArt.folder(id)}/${layer.name}.svg': await rootBundle.load('${SceneArt.folder(id)}/${layer.name}.svg'),
};

/// Serves bytes read ahead, only once [release] completes, so a test decides
/// when a load finishes.
class _HeldBundle extends CachingAssetBundle {
  _HeldBundle(this._bytes);

  final Map<String, ByteData> _bytes;
  final release = Completer<void>();

  @override
  Future<ByteData> load(String key) async {
    await release.future;
    return _bytes[key]!;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Shows [frame] in a box of [box] logical pixels at 1x.
  Future<void> show(WidgetTester tester, Widget frame, {Size box = const Size(412, 300)}) async {
    tester.view.physicalSize = box;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(frame);
  }

  // First, before anything has loaded the street.
  testWidgets('a view loads its own scene, on the plain backdrop until it is ready', (tester) async {
    final held = _HeldBundle(await tester.runAsync(() => _bytes('street')) ?? const {});
    expect(SceneArt.ready('street'), isNull);
    unawaited(SceneArt.load('street', bundle: held));
    await show(tester, sceneFrame('street'));
    expect(await _pixel(tester, const Offset(206, 20)), _plainWall);
    held.release.complete();
    await tester.pump();
    await tester.pump();
    expect(SceneArt.ready('street'), isNotNull);
    expect(await _pixel(tester, const Offset(206, 20)), isNot(_plainWall));
  });

  group('the kit', () {
    test('every scene loads each of its layers, a back layer always among them', () async {
      for (final MapEntry(key: id, value: layers) in sceneLayers.entries) {
        final art = await SceneArt.load(id);
        expect(art, isNotNull, reason: id);
        expect(identical(SceneArt.ready(id), art), isTrue, reason: '$id is shared once loaded');
        expect(layers, contains(SceneLayer.back), reason: id);
        for (final layer in SceneLayer.values) {
          expect(art![layer] != null, layers.contains(layer), reason: '$id/${layer.name}');
        }
      }
    });

    test('an id without art loads as nothing', () async {
      expect(await SceneArt.load('nowhere'), isNull);
      expect(SceneArt.ready('nowhere'), isNull);
    });

    test('every lesson is set in a scene with art', () async {
      Future<Map<String, dynamic>> json(String asset) async =>
          jsonDecode(await rootBundle.loadString(asset)) as Map<String, dynamic>;
      final index = await json('assets/content/index.json');
      final lessons = (index['lessons'] as List<dynamic>).cast<Map<String, dynamic>>();
      expect(lessons, isNotEmpty);
      for (final entry in lessons) {
        final lesson = await json('assets/content/lessons/${entry['id']}.json');
        expect(sceneLayers.keys, contains(lesson['scene']), reason: '${entry['id']}');
      }
    });
  });

  group('art budget', () {
    test(
      'layers ship compiled on the scene artboard: plain fills, no layers, clips, masks, blurs, text or images',
      () async {
        for (final MapEntry(key: id, value: layers) in sceneLayers.entries) {
          for (final layer in layers) {
            final ops = await _ops(id, layer);
            final where = '$id/${layer.name}';
            expect(ops.size, SceneStage.size, reason: where);
            expect(ops['draw'], greaterThan(0), reason: where);
            for (final op in ['saveLayer', 'clip', 'mask', 'blur', 'text', 'image', 'pattern']) {
              expect(ops[op], 0, reason: '$where: $op');
            }
          }
        }
      },
    );

    test('a scene frame stays within 80 path draws', () async {
      // Every layer is redrawn each frame the cast animates, so a scene may
      // cost what its two characters cost (40 draws each), no more. The
      // drifting sky is drawn twice to cover its seam.
      for (final MapEntry(key: id, value: layers) in sceneLayers.entries) {
        var total = 0;
        for (final layer in layers) {
          total += (await _ops(id, layer))['draw'] * (layer == SceneLayer.sky ? 2 : 1);
        }
        expect(total, lessThanOrEqualTo(80), reason: '$id draws $total');
      }
    });

    test('a sky tiles: only its full-width fill reaches past the artboard sides', () async {
      final width = SceneStage.size.width;
      for (final id in sceneLayers.keys.where((id) => sceneLayers[id]!.contains(SceneLayer.sky))) {
        final ops = await _ops(id, SceneLayer.sky);
        for (final b in ops.bounds.values) {
          if (b.left >= 0 && b.right <= width) continue;
          // The fill overhangs both sides, so two copies overlap at the seam.
          expect(
            (b.left < 0, b.right > width, b.left >= -2, b.right <= width + 2),
            (true, true, true, true),
            reason: id,
          );
        }
      }
    });

    test('front layers keep clear of the faces and shoulders on the marks', () async {
      // Roughly where a cast member's hair, face and shoulders are on each mark.
      final faces = [
        for (final mark in [SceneStage.left, SceneStage.right]) Rect.fromLTRB(mark.dx - 66, 40, mark.dx + 66, 216),
      ];
      for (final id in sceneLayers.keys.where((id) => sceneLayers[id]!.contains(SceneLayer.front))) {
        final ops = await _ops(id, SceneLayer.front);
        for (final b in ops.bounds.values) {
          for (final face in faces) {
            expect(b.overlaps(face), isFalse, reason: '$id: a front shape at $b covers $face');
          }
        }
      }
    });
  });

  group('the stage', () {
    test('cover fills the box, crops the sides first and keeps the floor', () {
      expect(SceneStage.cover(const Size(480, 300)), const Rect.fromLTWH(0, 0, 480, 300));
      expect(SceneStage.cover(const Size(412, 300)), const Rect.fromLTWH(-34, 0, 480, 300));
      final tall = SceneStage.cover(const Size(372, 398));
      expect(tall.height, 398);
      expect(tall.center.dx, closeTo(186, 1e-9));
      final wide = SceneStage.cover(const Size(800, 300));
      expect(wide.width, 800);
      expect(wide.bottom, 300, reason: 'the sky is cropped, not the floor');
    });

    test('place stands a character with its feet on the mark, castHeight tall', () {
      for (final rig in castRigs.values) {
        for (final mark in [SceneStage.left, SceneStage.right]) {
          final rect = SceneStage.place(rig, mark);
          final scale = SceneStage.castHeight / Stage.size.height;
          expect(rect.size, Stage.size * scale);
          final feet = rect.topLeft + (Stage.artOrigin + rig.base) * scale;
          expect(feet.dx, closeTo(mark.dx, 1e-9));
          expect(feet.dy, closeTo(mark.dy, 1e-9));
        }
      }
    });

    test('the marks sit inside the part every phone shows', () {
      expect(SceneStage.safe.contains(SceneStage.left), isTrue);
      expect(SceneStage.safe.contains(SceneStage.right), isTrue);
    });
  });

  group('the view', () {
    setUpAll(() async {
      for (final id in sceneLayers.keys) {
        await SceneArt.load(id);
      }
    });

    // Fills the whole artboard, so wherever the slot shows, this colour shows.
    const slotColour = Color(0xFFFF00FF);
    const slot = SizedBox.expand(child: ColoredBox(color: slotColour));

    testWidgets('the slot lies on the artboard, over the back layer and under the front one', (tester) async {
      await show(tester, sceneFrame('shop', cast: const [Positioned.fill(child: slot)]));
      // The shop's counter (front layer) stands at artboard (300, 260); the
      // box crops 34 from each side.
      expect(await _pixel(tester, const Offset(300 - 34, 260)), isNot(slotColour));
      expect(await _pixel(tester, const Offset(300 - 34, 120)), slotColour);
    });

    testWidgets('an id without art shows a plain wall and floor, and the slot still lines up', (tester) async {
      var laidOut = Size.zero;
      await show(
        tester,
        sceneFrame(
          'nowhere',
          cast: [
            Positioned.fill(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  laidOut = constraints.biggest;
                  return const SizedBox();
                },
              ),
            ),
          ],
        ),
      );
      expect(laidOut, SceneStage.size);
      expect(await _pixel(tester, const Offset(206, 20)), _plainWall);
      expect(await _pixel(tester, const Offset(206, 290)), const Color(0xFFF3EADB));
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('the sky drifts while motion is allowed', (tester) async {
      await show(tester, sceneFrame('campus-gate', motion: true));
      expect(tester.hasRunningAnimations, isTrue);
      final before = await _frame(tester);
      await tester.pump(const Duration(seconds: 20));
      expect(await _frame(tester), isNot(equals(before)));
    });

    testWidgets('with less motion the sky holds still', (tester) async {
      await show(tester, sceneFrame('campus-gate'));
      expect(tester.hasRunningAnimations, isFalse);
      final before = await _frame(tester);
      await tester.pump(const Duration(seconds: 20));
      expect(await _frame(tester), equals(before));
    });

    testWidgets('asking for less motion mid-scene stops the drift where it is', (tester) async {
      await show(tester, sceneFrame('campus-gate', motion: true));
      await tester.pump(const Duration(seconds: 20));
      await tester.pumpWidget(sceneFrame('campus-gate'));
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('a scene without a sky never ticks', (tester) async {
      await show(tester, sceneFrame('canteen', motion: true));
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('in an unbounded column it takes the artboard shape', (tester) async {
      await show(
        tester,
        const Directionality(
          textDirection: TextDirection.ltr,
          child: SingleChildScrollView(child: SceneView(id: 'classroom')),
        ),
        box: const Size(360, 800),
      );
      expect(tester.getSize(find.byType(SceneView)), Size(360, 360 / SceneStage.size.aspectRatio));
    });
  });
}
