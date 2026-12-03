import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:kiyo/app/theme.dart';
import 'package:kiyo/core/content/content.dart';
import 'package:kiyo/l10n/app_localizations.dart';

/// A sign word drawn on its board, the way such boards look on a Sri Lankan street. [sign]'s kind gives the shape
/// and colours: the destination board on a bus's front with its route number in a box of its own, a street name
/// plate on its pole, a shop's sign over its awning, a government office's board on its posts; a word without a sign
/// goes on a plain notice. The Sinhala is as large as the board allows, on one line or on two broken between words;
/// a word too long for the board shrinks instead of breaking.
class SignBoard extends StatelessWidget {
  const SignBoard({super.key, required this.word, this.sign});

  final Phrase word;
  final Sign? sign;

  /// The widest a board is drawn, so it keeps a sign's proportions on a tablet.
  static const maxWidth = 420.0;

  SignKind get kind => sign?.kind ?? SignKind.notice;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final extra = sign?.extra;
    final bus = kind == SignKind.bus;
    final label = [
      switch (kind) {
        SignKind.bus => l.signBus,
        SignKind.street => l.signStreet,
        SignKind.shop => l.signShop,
        SignKind.office => l.signOffice,
        SignKind.notice => l.signNotice,
      },
      if (bus && extra != null) l.signRoute(extra),
      word.si,
      if (!bus && extra != null) extra,
    ].join(', ');
    return Semantics(
      container: true,
      image: true,
      label: label,
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = math.min(constraints.maxWidth, maxWidth);
          return bus
              ? _BusBoard(destination: word.si, route: extra, width: width)
              : _PlateBoard(kind: kind, text: word.si, extra: extra, width: width);
        },
      ),
    );
  }
}

/// How deep every board's ledge is, as the kit's raised faces have one.
const _depth = 6.0;

/// The slate of poles and posts, as in the scenes.
const _steelLight = Color(0xFF52646B);
const _steelDark = Color(0xFF7D8F96);

TextStyle _sinhala(Color color, double size, FontWeight weight, {List<Shadow>? shadows}) => TextStyle(
  fontFamily: 'NotoSansSinhala',
  fontFamilyFallback: const ['Nunito'],
  fontSize: size,
  fontWeight: weight,
  height: 1.25,
  color: color,
  shadows: shadows,
);

/// Words laid out for a board: the style at its fitted size, the width of the widest line and the height of all of
/// them, and how many lines there are.
typedef _Fitted = ({TextStyle style, double width, double height, int lines});

final _space = RegExp(r'\s+');

/// [text] as large as [style]'s size allows within [width]: on one line, or on two broken between words when one
/// line would have to shrink a good deal more. A single word only ever shrinks.
_Fitted _fit(String text, TextStyle style, {required double width}) {
  final painter = TextPainter(textDirection: TextDirection.ltr, textScaler: TextScaler.noScaling);
  try {
    final size = style.fontSize!;
    double measure(String line, double at) {
      painter.text = TextSpan(
        text: line,
        style: style.copyWith(fontSize: at),
      );
      painter.layout();
      return painter.width;
    }

    // Text doesn't scale exactly with its size, so measure again after each shrink.
    double sizeFor(List<String> lines) {
      var at = size;
      for (var pass = 0; pass < 4; pass++) {
        final widest = lines.map((line) => measure(line, at)).reduce(math.max);
        if (widest <= width) return at;
        at = at * width / widest * 0.99;
      }
      return at;
    }

    final words = text.trim().split(_space);
    var lines = [words.join(' ')];
    var at = sizeFor(lines);
    if (at < size && words.length > 1) {
      // The break that leaves the longer line shortest.
      var best = lines;
      var narrowest = double.infinity;
      for (var k = 1; k < words.length; k++) {
        final split = [words.take(k).join(' '), words.skip(k).join(' ')];
        final widest = split.map((line) => measure(line, size)).reduce(math.max);
        if (widest < narrowest) (best, narrowest) = (split, widest);
      }
      final two = sizeFor(best);
      // One line reads best; two only when they let the words be clearly larger.
      if (two > at * 1.2) (lines, at) = (best, two);
    }
    final fitted = style.copyWith(fontSize: at);
    final widest = lines.map((line) => measure(line, at)).reduce(math.max);
    painter.text = TextSpan(text: lines.join('\n'), style: fitted);
    painter.layout();
    return (style: fitted, width: widest, height: painter.height, lines: lines.length);
  } finally {
    painter.dispose();
  }
}

/// [text] set as [fit] laid it out, its lines centred. The box is as wide as the widest line, so the text breaks
/// only where [fit] found room to, between words.
class _Words extends StatelessWidget {
  const _Words(this.text, this.fit);

  final String text;
  final _Fitted fit;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: fit.width + 1,
    child: Text(
      text,
      style: fit.style,
      textAlign: TextAlign.center,
      softWrap: fit.lines > 1,
      maxLines: fit.lines,
      textScaler: TextScaler.noScaling,
    ),
  );
}

/// What holds a plate up, drawn under it.
enum _Mount {
  none(0),
  pole(48),
  posts(34),
  awning(34);

  const _Mount(this.height);

  final double height;
}

/// How a plate-shaped board is drawn: its colours, corners and framing, its words, and what holds it up.
class _Plate {
  const _Plate({
    required this.face,
    required this.edge,
    required this.ink,
    required this.radius,
    required this.padding,
    required this.size,
    required this.weight,
    required this.mount,
    this.rules = const [],
    this.screws,
  });

  final Color face;
  final Color edge;
  final Color ink;
  final double radius;
  final EdgeInsets padding;

  /// The Sinhala's size before the phone's text scale.
  final double size;
  final FontWeight weight;
  final _Mount mount;

  /// Frame lines inside the edge: how far in, how thick, and their colour.
  final List<(double, double, Color)> rules;

  /// The screw heads in the corners, if any.
  final Color? screws;

  /// Boards keep their own colours at night, a shade softer so the whites don't glare.
  static _Plate of(SignKind kind, {required bool dark}) => switch (kind) {
    // A street name plate: white on road-sign blue, framed in white.
    SignKind.street => _Plate(
      face: dark ? const Color(0xFF1D5CA6) : const Color(0xFF1F63B0),
      edge: dark ? const Color(0xFF0F3463) : const Color(0xFF164781),
      ink: dark ? const Color(0xFFF2F5FA) : Colors.white,
      radius: 12,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      size: 46,
      weight: FontWeight.w700,
      mount: _Mount.pole,
      rules: [(6, 3, dark ? const Color(0xFFE6ECF5) : Colors.white)],
    ),
    // A shop's own sign: deep red on bright yellow, over a striped awning.
    SignKind.shop => _Plate(
      face: const Color(0xFFFFB828),
      edge: dark ? const Color(0xFFB57900) : const Color(0xFFDA8E00),
      ink: const Color(0xFFB3261E),
      radius: 10,
      padding: const EdgeInsets.fromLTRB(22, 14, 22, 14),
      size: 50,
      weight: FontWeight.w800,
      mount: _Mount.awning,
      rules: const [(6, 2.5, Color(0xFFFFEDBF))],
    ),
    // A government office's board: cream on maroon in a double gold frame, on two posts.
    SignKind.office => _Plate(
      face: dark ? const Color(0xFF7A2236) : const Color(0xFF7C2236),
      edge: dark ? const Color(0xFF3F0F1B) : const Color(0xFF511524),
      ink: const Color(0xFFFFF0CC),
      radius: 8,
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
      size: 44,
      weight: FontWeight.w700,
      mount: _Mount.posts,
      rules: const [(6, 2.5, Color(0xFFF0C05A)), (11.5, 1.2, Color(0xFFF0C05A))],
    ),
    // A plain plate screwed to a wall: dark on white, a thin frame, a screw in each corner.
    SignKind.notice || SignKind.bus => _Plate(
      face: dark ? const Color(0xFFEDE6DA) : Colors.white,
      edge: dark ? const Color(0xFF9C9180) : const Color(0xFFDCCFB8),
      ink: const Color(0xFF1B2E35),
      radius: 14,
      padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 23),
      size: 46,
      weight: FontWeight.w700,
      mount: _Mount.none,
      rules: const [(13, 2.2, Color(0xE61B2E35))],
      screws: dark ? const Color(0xFFC4B9A6) : const Color(0xFFD5CBBA),
    ),
  };
}

class _PlateBoard extends StatelessWidget {
  const _PlateBoard({required this.kind, required this.text, required this.extra, required this.width});

  final SignKind kind;
  final String text;

  /// A smaller second line, such as the area under a street's name.
  final String? extra;
  final double width;

  @override
  Widget build(BuildContext context) {
    final c = KiyoColors.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final plate = _Plate.of(kind, dark: dark);
    final style = _sinhala(plate.ink, MediaQuery.textScalerOf(context).scale(plate.size), plate.weight);
    final fit = _fit(text, style, width: width - plate.padding.horizontal);
    final extra = this.extra;
    return SizedBox(
      width: width,
      child: CustomPaint(
        painter: _PlatePainter(
          kind: kind,
          shadow: c.shadow,
          ground: c.ledge,
          steel: dark ? _steelDark : _steelLight,
          dark: dark,
        ),
        child: Padding(
          padding: plate.padding.copyWith(bottom: plate.padding.bottom + _depth + plate.mount.height),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _Words(text, fit),
              if (extra != null)
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    extra,
                    maxLines: 1,
                    textScaler: TextScaler.noScaling,
                    style: fit.style.copyWith(
                      fontSize: style.fontSize! * 0.42,
                      fontWeight: FontWeight.w600,
                      color: plate.ink.withValues(alpha: 0.85),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A face on its ledge with a soft shadow under both, as the kit's raised surfaces are drawn.
void _slab(Canvas canvas, RRect face, {required Color color, required Color edge, required Color shadow}) {
  final ledge = face.shift(const Offset(0, _depth));
  canvas.drawRRect(
    ledge.shift(const Offset(0, 6)),
    Paint()
      ..color = shadow
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, Shadow.convertRadiusToSigma(12)),
  );
  canvas.drawRRect(ledge, Paint()..color = edge);
  canvas.drawRRect(face, Paint()..color = color);
}

/// A post from [top] down to [bottom] at [x], standing on its shadow.
void _post(
  Canvas canvas,
  double x,
  double top,
  double bottom,
  double width, {
  required Color steel,
  required Color ground,
}) {
  canvas.drawOval(
    Rect.fromCenter(center: Offset(x, bottom - 3), width: width * 3.2, height: 7),
    Paint()..color = ground,
  );
  final post = RRect.fromRectAndRadius(
    Rect.fromLTRB(x - width / 2, top, x + width / 2, bottom - 3),
    Radius.circular(width / 2),
  );
  canvas.drawRRect(post, Paint()..color = steel);
  // A strip of light down one side, so it reads as round.
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTRB(x - width / 2 + width * 0.18, top, x - width / 2 + width * 0.42, bottom - 6),
      Radius.circular(width * 0.12),
    ),
    Paint()..color = Colors.white.withValues(alpha: 0.18),
  );
}

class _PlatePainter extends CustomPainter {
  _PlatePainter({
    required this.kind,
    required this.shadow,
    required this.ground,
    required this.steel,
    required this.dark,
  }) : plate = _Plate.of(kind, dark: dark);

  final SignKind kind;
  final _Plate plate;
  final Color shadow;
  final Color ground;
  final Color steel;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final mount = plate.mount;
    final board = Rect.fromLTWH(0, 0, size.width, size.height - _depth - mount.height);
    final under = board.bottom + _depth;
    switch (mount) {
      case _Mount.pole:
        // A street sign stands high on its pole, which runs on out of the picture.
        final x = size.width / 2;
        final pole = Rect.fromLTRB(x - 6, board.bottom - 8, x + 6, size.height);
        Shader fading(Color color) => LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color, color, color.withValues(alpha: 0)],
          stops: const [0, 0.4, 1],
        ).createShader(pole);
        canvas.drawRect(pole, Paint()..shader = fading(steel));
        canvas.drawRect(
          Rect.fromLTRB(pole.left + 2.2, pole.top, pole.left + 5, pole.bottom),
          Paint()..shader = fading(Colors.white.withValues(alpha: 0.18)),
        );
        // The clamp that holds the plate.
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(x - 10, under - 1, 20, 8), const Radius.circular(2.5)),
          Paint()..color = Color.lerp(steel, Colors.black, 0.25)!,
        );
      case _Mount.posts:
        for (final x in [size.width * 0.17, size.width * 0.83]) {
          _post(canvas, x, board.bottom - 8, size.height, 11, steel: steel, ground: ground);
        }
      case _Mount.none || _Mount.awning:
        break;
    }
    final face = RRect.fromRectAndRadius(board, Radius.circular(plate.radius));
    if (mount == _Mount.awning) _awning(canvas, Rect.fromLTRB(4, under - 2, size.width - 4, size.height));
    _slab(canvas, face, color: plate.face, edge: plate.edge, shadow: shadow);
    for (final (inset, width, color) in plate.rules) {
      canvas.drawRRect(
        face.deflate(inset + width / 2),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = width,
      );
    }
    if (plate.screws case final screws?) {
      final slot = Paint()
        ..color = Color.lerp(screws, Colors.black, 0.35)!
        ..strokeWidth = 1.3
        ..strokeCap = StrokeCap.round;
      // In the margin outside the frame line, clear of the rounded corners.
      for (final corner in [board.topLeft, board.topRight, board.bottomLeft, board.bottomRight]) {
        final at = Offset(corner.dx + (corner.dx == 0 ? 7.5 : -7.5), corner.dy + (corner.dy == 0 ? 7.5 : -7.5));
        canvas.drawCircle(at, 3.2, Paint()..color = screws);
        canvas.drawLine(at.translate(-1.6, 1.6), at.translate(1.6, -1.6), slot);
      }
    }
  }

  /// A shop awning hanging in [area]: coral and white stripes with a scalloped hem, on a darker coral edge that
  /// keeps the white stripes apart from a pale page. An odd count puts coral at both ends.
  void _awning(Canvas canvas, Rect area) {
    var count = math.max(7, (area.width / 30).round());
    if (count.isEven) count++;
    final stripe = area.width / count;
    final hem = area.bottom - stripe / 2 - 3;
    final edge = Path()..addRect(Rect.fromLTRB(area.left, area.top, area.right, hem + 3));
    for (var i = 0; i < count; i++) {
      edge.addOval(Rect.fromCircle(center: Offset(area.left + (i + 0.5) * stripe, hem + 3), radius: stripe / 2));
    }
    canvas.drawPath(edge, Paint()..color = const Color(0xFFD9472F));
    final coral = Paint()..color = const Color(0xFFFF6B57);
    final white = Paint()..color = dark ? const Color(0xFFEFE4D3) : Colors.white;
    for (var i = 0; i < count; i++) {
      final left = area.left + i * stripe;
      final paint = i.isEven ? coral : white;
      canvas.drawRect(Rect.fromLTRB(left, area.top, left + stripe + 0.5, hem), paint);
      canvas.drawCircle(Offset(left + stripe / 2, hem), stripe / 2, paint);
    }
  }

  @override
  bool shouldRepaint(_PlatePainter old) =>
      old.kind != kind || old.dark != dark || old.shadow != shadow || old.ground != ground || old.steel != steel;
}

/// The top of a bus's front: the roof with its marker lights and mirrors, the destination board lit in amber with
/// the route number in a white box at its left, and the top of the windscreen.
class _BusBoard extends StatelessWidget {
  const _BusBoard({required this.destination, required this.route, required this.width});

  final String destination;
  final String? route;
  final double width;

  /// Room at each side for the mirrors, which stand out from the body.
  static const _mirror = 14.0;

  /// The board's inset from the body's sides, and the roof above it.
  static const _side = 12.0;
  static const _roof = 24.0;

  /// Inside the board, around its words.
  static const _pad = 10.0;

  /// The windscreen under the board, and the strip of body between them.
  static const _glass = 40.0;
  static const _between = 12.0;

  static const _amber = Color(0xFFFFC23D);
  static const _ink = Color(0xFF1B2E35);

  @override
  Widget build(BuildContext context) {
    final c = KiyoColors.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final scaler = MediaQuery.textScalerOf(context);
    final inner = width - 2 * (_mirror + _side + _pad);
    final route = this.route;
    var routeWidth = 0.0;
    TextStyle? routeStyle;
    if (route != null) {
      routeStyle = TextStyle(
        fontFamily: 'Nunito',
        // Capped, so at large text the number doesn't crowd out the name it serves.
        fontSize: math.min(scaler.scale(28), 38),
        fontWeight: FontWeight.w900,
        height: 1,
        color: _ink,
      );
      final painter = TextPainter(
        text: TextSpan(text: route, style: routeStyle),
        textDirection: TextDirection.ltr,
        textScaler: TextScaler.noScaling,
      )..layout();
      routeWidth = math.min(math.max(painter.width + 20, routeStyle.fontSize! * 1.7), inner * 0.3);
      painter.dispose();
    }
    final gap = route == null ? 0.0 : 12.0;
    final lit = _sinhala(
      _amber,
      scaler.scale(42),
      FontWeight.w700,
      shadows: [Shadow(color: _amber.withValues(alpha: 0.55), blurRadius: 10)],
    );
    final fit = _fit(destination, lit, width: inner - routeWidth - gap);
    final height = math.max(fit.height, routeStyle == null ? 0.0 : routeStyle.fontSize! + 18);
    return SizedBox(
      width: width,
      child: CustomPaint(
        painter: _BusPainter(boardHeight: height + 2 * _pad, shadow: c.shadow, dark: dark),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            _mirror + _side + _pad,
            _roof + _pad,
            _mirror + _side + _pad,
            _pad + _between + _glass + _depth,
          ),
          child: SizedBox(
            height: height,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (route != null) ...[
                  SizedBox(
                    width: routeWidth,
                    child: DecoratedBox(
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(route, maxLines: 1, style: routeStyle, textScaler: TextScaler.noScaling),
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: gap),
                ],
                Expanded(child: Center(child: _Words(destination, fit))),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BusPainter extends CustomPainter {
  const _BusPainter({required this.boardHeight, required this.shadow, required this.dark});

  final double boardHeight;
  final Color shadow;
  final bool dark;

  static const _body = Color(0xFF2DB5A6);
  static const _cap = Color(0xFF14A89A);
  static const _lamp = Color(0xFFFFE08A);

  @override
  void paint(Canvas canvas, Size size) {
    const m = _BusBoard._mirror;
    final body = Rect.fromLTRB(m, 0, size.width - m, size.height - _depth);
    final shape = RRect.fromRectAndCorners(
      body,
      topLeft: const Radius.circular(30),
      topRight: const Radius.circular(30),
      bottomLeft: const Radius.circular(14),
      bottomRight: const Radius.circular(14),
    );
    _mirrors(canvas, body, _BusBoard._roof + boardHeight + _BusBoard._between);
    _slab(canvas, shape, color: _body, edge: dark ? const Color(0xFF0A6B61) : const Color(0xFF0E8C7F), shadow: shadow);
    canvas.save();
    canvas.clipRRect(shape);
    // The roof's darker cap with its two marker lamps.
    canvas.drawRect(Rect.fromLTRB(body.left, 0, body.right, 14), Paint()..color = _cap);
    for (final x in [body.left + body.width * 0.2, body.right - body.width * 0.2]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(x, 7), width: 24, height: 7),
          const Radius.circular(3.5),
        ),
        Paint()..color = _lamp,
      );
    }
    // The board, a dark panel set into the body.
    final board = RRect.fromRectAndRadius(
      Rect.fromLTWH(body.left + _BusBoard._side, _BusBoard._roof, body.width - 2 * _BusBoard._side, boardHeight),
      const Radius.circular(10),
    );
    canvas.drawRRect(board.inflate(3), Paint()..color = const Color(0xFF0E8C7F));
    canvas.drawRRect(board, Paint()..color = const Color(0xFF16262C));
    // The windscreen, cut off by the foot of the drawing, in two panes with a glint on each.
    final top = board.bottom + _BusBoard._between;
    final glass = RRect.fromRectAndCorners(
      Rect.fromLTRB(body.left + _BusBoard._side, top, body.right - _BusBoard._side, body.bottom + 20),
      topLeft: const Radius.circular(12),
      topRight: const Radius.circular(12),
    );
    canvas.drawRRect(glass, Paint()..color = dark ? const Color(0xFF3B666C) : const Color(0xFFDDF3EF));
    final glint = Paint()..color = Colors.white.withValues(alpha: dark ? 0.22 : 0.75);
    for (final x in [glass.left + glass.width * 0.12, glass.left + glass.width * 0.62]) {
      canvas.drawPath(
        Path()
          ..moveTo(x + 22, top)
          ..lineTo(x + 34, top)
          ..lineTo(x + 12, body.bottom)
          ..lineTo(x, body.bottom)
          ..close(),
        glint,
      );
    }
    canvas.drawRect(
      Rect.fromCenter(center: Offset(body.center.dx, top + 30), width: 8, height: 60),
      Paint()..color = _body,
    );
    canvas.restore();
  }

  /// The mirrors on their arms, reaching out from the roof's corners and hanging beside the windscreen, which
  /// starts at [glass].
  void _mirrors(Canvas canvas, Rect body, double glass) {
    final arm = Paint()
      ..color = dark ? _steelDark : _steelLight
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final side in [-1.0, 1.0]) {
      final x = side < 0 ? body.left : body.right;
      final out = x + side * 8;
      canvas.drawPath(
        Path()
          ..moveTo(x - side * 6, 16)
          ..quadraticBezierTo(out, 12, out, 28)
          ..lineTo(out, glass),
        arm,
      );
      final mirror = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(out, glass + 12), width: 11, height: 28),
        const Radius.circular(4),
      );
      canvas.drawRRect(mirror, Paint()..color = const Color(0xFF1B2E35));
      canvas.drawRRect(mirror.deflate(2.2), Paint()..color = const Color(0xFF6F8F97));
    }
  }

  @override
  bool shouldRepaint(_BusPainter old) => old.boardHeight != boardHeight || old.shadow != shadow || old.dark != dark;
}
