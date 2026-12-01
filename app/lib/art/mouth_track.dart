import 'package:equatable/equatable.dart';

/// A clip's mouth shapes, sampled at [fps]: 0 closed, 1 small, 2 open, 3 wide.
class MouthTrack extends Equatable {
  MouthTrack({required this.fps, required List<int> shapes}) : shapes = List.unmodifiable(shapes) {
    if (fps <= 0) throw ArgumentError.value(fps, 'fps');
    if (shapes.any((s) => s < 0 || s > 3)) {
      throw ArgumentError('mouth shapes must be 0 to 3');
    }
  }

  /// Reads a packed track, one digit per frame at [packedFps], as the lesson
  /// tools write it into each clip's `mouth` (for example '0012332100').
  factory MouthTrack.fromDigits(String digits) {
    final shapes = List.generate(digits.length, (i) {
      final shape = digits.codeUnitAt(i) - _zero;
      if (shape < 0 || shape > 3) {
        throw FormatException('mouth shapes are the digits 0 to 3', digits, i);
      }
      return shape;
    });
    return MouthTrack(fps: packedFps, shapes: shapes);
  }

  /// The frame rate of the packed tracks in the lessons.
  static const packedFps = 30;
  static final int _zero = '0'.codeUnitAt(0);

  final int fps;
  final List<int> shapes;

  Duration get duration => Duration(microseconds: shapes.length * Duration.microsecondsPerSecond ~/ fps);

  /// The shape at a playback [position]: shapes[floor(ms * fps / 1000)],
  /// closed before and after the clip.
  int shapeAt(Duration position) {
    if (position.isNegative) return 0;
    final index = position.inMicroseconds * fps ~/ Duration.microsecondsPerSecond;
    return index < shapes.length ? shapes[index] : 0;
  }

  /// A copy for display. Long holds of the wide shape read as shouting, so
  /// after a short [attack] they relax to open, with a wide pulse every
  /// [period] frames to keep the jaw alive. Timing is unchanged.
  MouthTrack relaxed({int attack = 3, int period = 4}) {
    final out = [...shapes];
    var start = 0;
    while (start < shapes.length) {
      var end = start;
      while (end < shapes.length && shapes[end] == shapes[start]) {
        end++;
      }
      if (shapes[start] == 3 && end - start > attack + 1) {
        for (var k = attack; k < end - start; k++) {
          out[start + k] = (k - attack) % period == period - 1 ? 3 : 2;
        }
      }
      start = end;
    }
    return MouthTrack(fps: fps, shapes: out);
  }

  /// Mean openness (0 to 1) over the [window] before [position]; drives the
  /// head nods, which should follow the voice's energy rather than each frame.
  double energyAt(Duration position, Duration window) {
    const samples = 5;
    var sum = 0;
    for (var i = 0; i < samples; i++) {
      sum += shapeAt(position - window * (i / (samples - 1)));
    }
    return sum / (samples * 3);
  }

  @override
  List<Object> get props => [fps, shapes];
}
