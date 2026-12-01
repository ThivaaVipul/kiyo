import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/art/cast.dart';
import 'package:kiyo/art/character_art.dart';
import 'package:kiyo/art/rig.dart';
import 'package:vector_graphics_codec/vector_graphics_codec.dart';

/// Counts the drawing operations in a compiled part and notes its size.
class _Ops implements VectorGraphicsCodecListener {
  final counts = <String, int>{};
  Size? size;

  int operator [](String op) => counts[op] ?? 0;

  void _add(String op) => counts.update(op, (n) => n + 1, ifAbsent: () => 1);

  @override
  void onSize(double width, double height) => size = Size(width, height);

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
  dynamic noSuchMethod(Invocation invocation) => null;
}

/// Decodes a part exactly as the app loads it (the asset transformer's output).
Future<_Ops> _ops(String id, Part part) async {
  final ops = _Ops();
  const VectorGraphicsCodec().decode(await rootBundle.load('${CharacterArt.folder(id)}/${part.file}.svg'), ops);
  return ops;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every character loads with its rig', () async {
    for (final MapEntry(key: id, value: rig) in castRigs.entries) {
      final art = await CharacterArt.load(id);
      expect(art.rig, rig);
      art.dispose();
    }
  });

  test('everyone who speaks in a lesson is drawn', () async {
    Future<Map<String, dynamic>> json(String asset) async =>
        jsonDecode(await rootBundle.loadString(asset)) as Map<String, dynamic>;
    final index = await json('assets/content/index.json');
    final speakers = <String>{};
    for (final entry in (index['lessons'] as List<dynamic>).cast<Map<String, dynamic>>()) {
      final lesson = await json('assets/content/lessons/${entry['id']}.json');
      speakers
        ..add(lesson['narrator'] as String)
        ..addAll((lesson['cast'] as Map<String, dynamic>).keys);
    }
    expect(speakers, isNotEmpty);
    expect(castRigs.keys, containsAll(speakers));
  });

  test('a character without a rig is refused', () async {
    await expectLater(CharacterArt.load('nobody'), throwsArgumentError);
  });

  group('art budget', () {
    test('parts ship compiled on the shared artboard: plain fills, no layers, clips, masks or blurs', () async {
      for (final id in castRigs.keys) {
        for (final part in Part.values) {
          final ops = await _ops(id, part);
          final where = '$id/${part.file}';
          expect(ops.size, Rig.artboard, reason: where);
          expect(ops['draw'], greaterThan(0), reason: where);
          for (final op in ['saveLayer', 'clip', 'mask', 'blur']) {
            expect(ops[op], 0, reason: '$where: $op');
          }
        }
      }
    });

    test('a frame of a character stays within 40 path draws', () async {
      // A frame draws one eye part and one mouth part; count the busiest.
      const eyes = {Part.eyesOpen, Part.eyesClosed};
      const mouths = {Part.mouthClosed, Part.mouthSmall, Part.mouthOpen, Part.mouthWide};
      for (final id in castRigs.keys) {
        var total = 0;
        var eye = 0;
        var mouth = 0;
        for (final part in Part.values) {
          final draws = (await _ops(id, part))['draw'];
          if (eyes.contains(part)) {
            eye = math.max(eye, draws);
          } else if (mouths.contains(part)) {
            mouth = math.max(mouth, draws);
          } else {
            total += draws;
          }
        }
        expect(total + eye + mouth, lessThanOrEqualTo(40), reason: '$id draws ${total + eye + mouth}');
      }
    });
  });
}
