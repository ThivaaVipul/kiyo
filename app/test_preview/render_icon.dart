// Renders Kiyo's launcher icon from code: the adaptive icon (foreground, monochrome, background colour)
// and the legacy icon at every density into android/app/src/main/res, plus a preview sheet (launcher
// masks, small sizes, themed icons) into test_preview/out/icon/. Not part of the test suite. From app/:
//   flutter test test_preview/render_icon.dart
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

// Direction A.
const _teal = Color(0xFF14A89A);
const _ledge = Color(0xFF0B7A70);
const _mango = Color(0xFFFFB020);
const _coral = Color(0xFFFF6B57);
const _ink = Color(0xFF1B2E35);
const _cream = Color(0xFFFFF8EE);

const _res = 'android/app/src/main/res';
const _out = 'test_preview/out/icon';

/// Pixels per dp in each density bucket.
const _densities = {'mdpi': 1.0, 'hdpi': 1.5, 'xhdpi': 2.0, 'xxhdpi': 3.0, 'xxxhdpi': 4.0};

// The adaptive icon grid in dp: each layer is 108 square, a launcher mask shows the middle 72, and every
// mask shows the middle circle of radius 33 (the safe zone).
const _grid = 108.0;
const _shown = 72.0;
const _safeRadius = 33.0;
const _center = Offset(54, 54);

/// How far the ledge sits under the bubble, like the app's raised buttons.
const _ledgeDrop = 3.5;

/// The mark is drawn on a roomier grid, then shrunk by this much about the centre.
const _fit = 0.9;

void _fitted(Canvas canvas, void Function() paint) {
  canvas
    ..save()
    ..translate(_center.dx, _center.dy)
    ..scale(_fit)
    ..translate(-_center.dx, -_center.dy);
  paint();
  canvas.restore();
}

final _body = RRect.fromLTRBR(26, 27, 82, 70, const Radius.circular(19));

/// The speech bubble, body and tail as one outline.
Path _bubble() {
  final tail = Path()
    ..moveTo(37, 60)
    ..lineTo(56, 64)
    ..cubicTo(52, 72, 45, 77, 34, 80)
    ..cubicTo(38, 75, 40, 69, 37, 60)
    ..close();
  return Path.combine(PathOperation.union, Path()..addRRect(_body), tail);
}

Rect _eye(double x) => Rect.fromCenter(center: Offset(x, 45), width: 6.8, height: 8.6);

const _eyeXs = [45.5, 62.5];

/// An open smile: a flat top and a round bottom.
Path _mouth() => Path()
  ..moveTo(47.5, 52)
  ..quadraticBezierTo(54, 53, 60.5, 52)
  ..arcToPoint(const Offset(47.5, 52), radius: const Radius.circular(6.5))
  ..close();

/// The foreground layer in full colour, drawn in grid dp.
void _paintForeground(Canvas canvas) => _fitted(canvas, () {
  final bubble = _bubble();
  // The shine follows the top-left corner, as on the app's round buttons.
  final corner = Rect.fromCircle(center: Offset(_body.left + 19, _body.top + 19), radius: 14.5);
  canvas
    ..drawPath(bubble.shift(const Offset(0, _ledgeDrop)), Paint()..color = _ledge)
    ..drawPath(bubble, Paint()..color = _teal)
    ..drawArc(
      corner,
      math.pi * 1.06,
      math.pi * 0.36,
      false,
      Paint()
        ..color = const Color(0x4DFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round,
    );
  for (final x in _eyeXs) {
    canvas
      ..drawOval(_eye(x), Paint()..color = _ink)
      ..drawCircle(Offset(x + 1.2, 43.2), 1.4, Paint()..color = const Color(0xFFFFFFFF))
      ..drawOval(
        Rect.fromCenter(center: Offset(x + (x < 54 ? -6 : 6), 52.5), width: 6.6, height: 4.2),
        Paint()..color = _mango,
      );
  }
  final mouth = _mouth();
  canvas
    ..drawPath(mouth, Paint()..color = _ink)
    ..save()
    ..clipPath(mouth)
    ..drawOval(Rect.fromCenter(center: const Offset(54, 58.6), width: 8, height: 5.4), Paint()..color = _coral)
    ..restore();
});

/// The monochrome layer (Android 13 themed icons): the bubble with the face cut out.
void _paintMonochrome(Canvas canvas, Color color) => _fitted(canvas, () {
  var face = _mouth();
  for (final x in _eyeXs) {
    face = Path.combine(PathOperation.union, face, Path()..addOval(_eye(x)));
  }
  canvas.drawPath(Path.combine(PathOperation.difference, _bubble(), face), Paint()..color = color);
});

/// The icon as a launcher shows it: [size] pixels across the shown 72 dp, inside [mask].
void _paintMasked(Canvas canvas, double size, Path mask, {Color? themedBack, Color? themedFront}) {
  canvas
    ..save()
    ..scale(size / _shown)
    ..translate(-(_grid - _shown) / 2, -(_grid - _shown) / 2)
    ..clipPath(mask.shift(const Offset((_grid - _shown) / 2, (_grid - _shown) / 2)))
    ..drawRect(const Rect.fromLTWH(0, 0, _grid, _grid), Paint()..color = themedBack ?? _cream);
  if (themedFront != null) {
    _paintMonochrome(canvas, themedFront);
  } else {
    _paintForeground(canvas);
  }
  canvas.restore();
}

/// Launcher masks over the shown 72 dp.
final _masks = <String, Path>{
  'circle': Path()..addOval(const Rect.fromLTWH(0, 0, _shown, _shown)),
  'squircle': _squircle(),
  'rounded square': Path()..addRRect(RRect.fromLTRBR(0, 0, _shown, _shown, const Radius.circular(16))),
};

Path _squircle() {
  const r = _shown / 2;
  final path = Path();
  for (var i = 0; i <= 360; i++) {
    final t = i * math.pi / 180;
    final c = math.cos(t);
    final s = math.sin(t);
    // A superellipse with exponent 4.
    final point = Offset(r + r * c.sign * math.pow(c.abs(), 0.5), r + r * s.sign * math.pow(s.abs(), 0.5));
    i == 0 ? path.moveTo(point.dx, point.dy) : path.lineTo(point.dx, point.dy);
  }
  return path..close();
}

Future<ui.Image> _render(int width, int height, void Function(Canvas canvas) paint) {
  final recorder = ui.PictureRecorder();
  paint(Canvas(recorder));
  return recorder.endRecording().toImage(width, height);
}

Future<void> _savePng(ui.Image image, String path) async {
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  final file = File(path)..parent.createSync(recursive: true);
  await file.writeAsBytes(data!.buffer.asUint8List());
}

/// The farthest drawn pixel from the grid's centre, in dp.
Future<double> _reach(ui.Image image, double scale) async {
  final pixels = (await image.toByteData())!.buffer.asUint8List();
  var reach = 0.0;
  for (var y = 0; y < image.height; y++) {
    for (var x = 0; x < image.width; x++) {
      if (pixels[(y * image.width + x) * 4 + 3] < 8) continue;
      reach = math.max(reach, (Offset(x + 0.5, y + 0.5) / scale - _center).distance);
    }
  }
  return reach;
}

const _generated = '<!-- Made by test_preview/render_icon.dart; change it there and run it again. -->';

void main() {
  testWidgets('launcher icon', (tester) async {
    await tester.runAsync(() async {
      for (final MapEntry(key: bucket, value: scale) in _densities.entries) {
        final layer = (_grid * scale).round();
        final legacy = (48 * scale).round();
        final foreground = await _render(layer, layer, (canvas) => _paintForeground(canvas..scale(scale)));
        final monochrome = await _render(
          layer,
          layer,
          (canvas) => _paintMonochrome(canvas..scale(scale), const Color(0xFFFFFFFF)),
        );
        // The legacy icon: the round icon on a 44 dp disc with a 2 dp margin.
        final round = await _render(legacy, legacy, (canvas) {
          canvas.translate(2 * scale, 2 * scale);
          _paintMasked(canvas, 44 * scale, _masks['circle']!);
        });
        if (bucket == 'xxxhdpi') {
          expect(await _reach(foreground, scale), lessThanOrEqualTo(_safeRadius), reason: 'foreground');
          expect(await _reach(monochrome, scale), lessThanOrEqualTo(_safeRadius), reason: 'monochrome');
        }
        await _savePng(foreground, '$_res/mipmap-$bucket/ic_launcher_foreground.png');
        await _savePng(monochrome, '$_res/mipmap-$bucket/ic_launcher_monochrome.png');
        await _savePng(round, '$_res/mipmap-$bucket/ic_launcher.png');
      }
      File('$_res/mipmap-anydpi-v26/ic_launcher.xml')
        ..parent.createSync(recursive: true)
        ..writeAsStringSync('''
<?xml version="1.0" encoding="utf-8"?>
$_generated
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background" />
    <foreground android:drawable="@mipmap/ic_launcher_foreground" />
    <monochrome android:drawable="@mipmap/ic_launcher_monochrome" />
</adaptive-icon>
''');
      final hex = _cream.toARGB32().toRadixString(16).substring(2).toUpperCase();
      File('$_res/values/ic_launcher_background.xml').writeAsStringSync('''
<?xml version="1.0" encoding="utf-8"?>
$_generated
<resources>
    <color name="ic_launcher_background">#$hex</color>
</resources>
''');
      await _sheet();
    });
  });
}

/// Every launcher mask at 192 px; the circle at 96 down to 36 px, and the 48 and 36 px ones blown
/// up 4 times, pixel for pixel; themed icons and the icon on dark and light wallpapers.
Future<void> _sheet() async {
  const cell = 224.0;
  const wallpapers = [Color(0xFF1F2427), Color(0xFFE9EDEF)];
  final small = {
    for (final px in [48, 36])
      px: await _render(px, px, (canvas) => _paintMasked(canvas, px.toDouble(), _masks['circle']!)),
  };
  final sheet = await _render((cell * 4).round(), (cell * 3).round(), (canvas) {
    canvas.drawRect(const Rect.fromLTWH(0, 0, cell * 4, cell * 3), Paint()..color = const Color(0xFFFFFFFF));
    void at(double x, double y, double size, Path mask, {Color? back, Color? front}) {
      canvas
        ..save()
        ..translate(x, y);
      _paintMasked(canvas, size, mask, themedBack: back, themedFront: front);
      canvas.restore();
    }

    // Row 1: the masks, and the play-store-sized square.
    var x = 16.0;
    for (final mask in _masks.values) {
      at(x, 16, 192, mask);
      x += cell;
    }
    at(x, 16, 192, Path()..addRect(const Rect.fromLTWH(0, 0, _shown, _shown)));
    // Row 2: sizes, then 48 and 36 px magnified.
    x = 16;
    for (final px in [96.0, 72.0, 48.0, 36.0]) {
      at(x, cell + 16, px, _masks['circle']!);
      x += px + 16;
    }
    for (final MapEntry(key: px, value: image) in small.entries) {
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, px.toDouble(), px.toDouble()),
        Rect.fromLTWH(x, cell + 16, px * 4.0, px * 4.0),
        Paint()..filterQuality = FilterQuality.none,
      );
      x += px * 4 + 16;
    }
    // Row 3: on wallpapers in colour and themed.
    for (final (i, wall) in wallpapers.indexed) {
      final left = i * cell * 2;
      canvas.drawRect(Rect.fromLTWH(left, cell * 2, cell * 2, cell), Paint()..color = wall);
      at(left + 24, cell * 2 + 24, 64, _masks['circle']!);
      at(left + 112, cell * 2 + 24, 64, _masks['squircle']!);
      final dark = i == 0;
      at(
        left + 200,
        cell * 2 + 24,
        64,
        _masks['circle']!,
        back: dark ? const Color(0xFF2E3B36) : const Color(0xFFCDEBE4),
        front: dark ? const Color(0xFFBFE9DF) : const Color(0xFF0F4F47),
      );
      at(left + 24, cell * 2 + 112, 96, _masks['circle']!);
      at(
        left + 136,
        cell * 2 + 112,
        96,
        _masks['circle']!,
        back: dark ? const Color(0xFF2E3B36) : const Color(0xFFCDEBE4),
        front: dark ? const Color(0xFFBFE9DF) : const Color(0xFF0F4F47),
      );
    }
  });
  await _savePng(sheet, '$_out/sheet.png');
  await _savePng(
    await _render(
      512,
      512,
      (canvas) => _paintMasked(canvas, 512, Path()..addRect(const Rect.fromLTWH(0, 0, _shown, _shown))),
    ),
    '$_out/play_512.png',
  );
}
