import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/art/mouth_track.dart';

import '../support/art_harness.dart';

/// Every clip's packed mouth track in the bundled lessons, with the clip's
/// length in milliseconds, keyed by `<voice>/<phrase id>`.
Map<String, (String, int)> _lessonTracks() {
  final tracks = <String, (String, int)>{};
  final files = Directory('assets/content/lessons').listSync().whereType<File>().where((f) => f.path.endsWith('.json'));
  for (final file in files) {
    final lesson = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    for (final phrase in (lesson['phrases'] as List<dynamic>).cast<Map<String, dynamic>>()) {
      final clips = (phrase['clips'] as Map<String, dynamic>).cast<String, Map<String, dynamic>>();
      for (final MapEntry(key: voice, value: clip) in clips.entries) {
        tracks['$voice/${phrase['id']}'] = (clip['mouth'] as String, clip['ms'] as int);
      }
    }
  }
  return tracks;
}

void main() {
  group('shapeAt', () {
    final track = MouthTrack(fps: 30, shapes: [0, 1, 2, 3]);

    test('is shapes[floor(ms * fps / 1000)]', () {
      expect(track.shapeAt(Duration.zero), 0);
      expect(track.shapeAt(const Duration(milliseconds: 33)), 0);
      expect(track.shapeAt(const Duration(milliseconds: 34)), 1);
      expect(track.shapeAt(const Duration(milliseconds: 66)), 1);
      expect(track.shapeAt(const Duration(milliseconds: 67)), 2);
      expect(track.shapeAt(const Duration(milliseconds: 100)), 3);
      expect(track.shapeAt(const Duration(milliseconds: 133)), 3);
    });

    test('is closed before and after the clip', () {
      expect(track.shapeAt(const Duration(milliseconds: -1)), 0);
      expect(track.shapeAt(const Duration(milliseconds: 134)), 0);
      expect(track.shapeAt(const Duration(seconds: 9)), 0);
    });
  });

  test('rejects bad shapes and rates', () {
    expect(() => MouthTrack(fps: 30, shapes: [0, 4]), throwsArgumentError);
    expect(() => MouthTrack(fps: 30, shapes: [-1]), throwsArgumentError);
    expect(() => MouthTrack(fps: 0, shapes: [0]), throwsArgumentError);
  });

  group('fromDigits', () {
    test('reads one digit a frame at 30 fps', () {
      final track = MouthTrack.fromDigits('0012332100');
      expect(track.fps, 30);
      expect(track.shapes, [0, 0, 1, 2, 3, 3, 2, 1, 0, 0]);
      expect(track.duration, const Duration(microseconds: 333333));
      expect(track, MouthTrack(fps: 30, shapes: const [0, 0, 1, 2, 3, 3, 2, 1, 0, 0]));
      expect(MouthTrack.fromDigits('').duration, Duration.zero);
    });

    test('rejects anything but the digits 0 to 3', () {
      for (final bad in ['0124', '01 2', '0a', '-1', '0.5']) {
        expect(() => MouthTrack.fromDigits(bad), throwsFormatException, reason: bad);
      }
    });

    test('reads every clip of the bundled lessons: closed at both ends, as long as its clip', () {
      final tracks = _lessonTracks();
      expect(tracks, isNotEmpty);
      for (final MapEntry(key: clip, value: (digits, ms)) in tracks.entries) {
        final track = MouthTrack.fromDigits(digits);
        expect(track.shapes.first, 0, reason: clip);
        expect(track.shapes.last, 0, reason: clip);
        // The tools round the clip up to whole frames.
        expect(track.duration.inMicroseconds - ms * 1000, inInclusiveRange(0, 1e6 ~/ 30), reason: clip);
      }
    });
  });

  group('relaxed', () {
    test('breaks long holds of wide into open with wide pulses', () {
      final track = MouthTrack.fromDigits('03333333333310');
      expect(track.relaxed().shapes, MouthTrack.fromDigits('03332223222310').shapes);
    });

    test('leaves short wide runs and other shapes alone', () {
      final track = MouthTrack.fromDigits('0333312222220');
      expect(track.relaxed(), track);
    });

    test('keeps timing: same length, same closed frames', () {
      for (final digits in [sampleMouth, for (final (digits, _) in _lessonTracks().values) digits]) {
        final clip = MouthTrack.fromDigits(digits);
        final relaxed = clip.relaxed();
        expect(relaxed.shapes.length, clip.shapes.length);
        for (var i = 0; i < clip.shapes.length; i++) {
          expect(relaxed.shapes[i] == 0, clip.shapes[i] == 0, reason: '$digits frame $i');
        }
      }
    });
  });

  test('energy stays between 0 and 1 and follows the voice', () {
    final track = MouthTrack.fromDigits('00033300');
    const window = Duration(milliseconds: 100);
    expect(track.energyAt(Duration.zero, window), 0);
    final loud = track.energyAt(const Duration(milliseconds: 190), window);
    expect(loud, greaterThan(0.5));
    expect(loud, lessThanOrEqualTo(1));
  });
}
