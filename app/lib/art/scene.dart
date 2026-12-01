import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:kiyo/art/rig.dart';
import 'package:vector_graphics/vector_graphics.dart';

/// A scene's drawing layers, back to front. Each is one SVG in the scene's
/// folder ([SceneArt.folder]), named after the layer and drawn on the shared
/// artboard ([SceneStage.size]).
enum SceneLayer {
  /// The sky and its clouds. It drifts slowly while motion is allowed, so it
  /// tiles across: its art never crosses the artboard's sides.
  sky,

  /// Everything behind the cast. In a scene with a sky layer, it leaves the
  /// sky open.
  back,

  /// Things in front of the cast, such as the shop's counter.
  front,
}

/// Every scene with art, by the ids lessons give in their `scene` field, with
/// the layers it has. A lesson whose scene is missing here gets a plain
/// backdrop.
const sceneLayers = <String, List<SceneLayer>>{
  'campus-gate': [SceneLayer.sky, SceneLayer.back, SceneLayer.front],
  'classroom': [SceneLayer.sky, SceneLayer.back, SceneLayer.front],
  'shop': [SceneLayer.sky, SceneLayer.back, SceneLayer.front],
  'bus-stop': [SceneLayer.sky, SceneLayer.back, SceneLayer.front],
  'street': [SceneLayer.sky, SceneLayer.back, SceneLayer.front],
  'canteen': [SceneLayer.back, SceneLayer.front],
};

/// The space every scene is drawn in, and where its two speakers stand.
abstract final class SceneStage {
  /// The artboard every layer of every scene is drawn on.
  static const size = Size(480, 300);

  /// What any box at least 16:15 wide shows, a phone's 412 x 300 header
  /// among them; the scenery beyond it is cropped first.
  static const safe = Rect.fromLTRB(80, 0, 400, 300);

  /// Where the learner's feet stand. Front layers are drawn around the two
  /// marks: the shop's counter, for one, stands in front of [right].
  static const left = Offset(160, 290);

  /// Where the person the learner talks to stands.
  static const right = Offset(320, 290);

  /// How tall a character's [Stage] is drawn on a mark: two of the cast then
  /// fit inside [safe] with room between them, and heads clear the front
  /// layers.
  static const castHeight = 300.0;

  /// Where a character's [Stage] goes in a [SceneView]'s slot to stand on
  /// [mark]: [castHeight] tall, with the [rig]'s base (its feet) on the mark.
  static Rect place(Rig rig, Offset mark) {
    final scale = castHeight / Stage.size.height;
    final feet = (Stage.artOrigin + rig.base) * scale;
    return Offset(mark.dx - feet.dx, mark.dy - feet.dy) & Stage.size * scale;
  }

  /// Where the artboard lands in a box of [box]: scaled to cover it, centred
  /// across and standing on its bottom edge, so the sides and then the sky
  /// are cropped, never the floor.
  static Rect cover(Size box) {
    final scale = math.max(box.width / size.width, box.height / size.height);
    final width = size.width * scale;
    final height = size.height * scale;
    return Rect.fromLTWH((box.width - width) / 2, box.height - height, width, height);
  }
}

/// A scene's layers, compiled to pictures once and shared by every view.
class SceneArt {
  SceneArt._(this.id, this._pictures);

  final String id;
  final Map<SceneLayer, ui.Picture> _pictures;

  /// The picture of [layer], or null when the scene has no such layer.
  ui.Picture? operator [](SceneLayer layer) => _pictures[layer];

  /// The asset folder of the scene [id]'s layers.
  static String folder(String id) => 'assets/art/scenes/$id';

  static final _loads = <String, Future<SceneArt>>{};
  static final _ready = <String, SceneArt>{};

  /// Loads the scene [id] once, from [bundle] (the app's by default); later
  /// calls and every [SceneView] of it share the result, which is null when
  /// [id] has no art. Await it before showing a scene to skip the plain
  /// backdrop's first frame.
  static Future<SceneArt?> load(String id, {AssetBundle? bundle}) {
    final ready = _ready[id];
    // A finished load answers at once: a future would answer through the
    // zone that started the load, which a test may have closed since.
    if (ready != null || !sceneLayers.containsKey(id)) return SynchronousFuture(ready);
    return _loads[id] ??= _load(id, bundle);
  }

  /// The scene [id] once [load] has finished with it, otherwise null.
  static SceneArt? ready(String id) => _ready[id];

  static Future<SceneArt> _load(String id, AssetBundle? bundle) async {
    final layers = sceneLayers[id]!;
    final pictures = await Future.wait(
      layers.map(
        (layer) => vg.loadPicture(
          AssetBytesLoader('${folder(id)}/${layer.name}.svg', assetBundle: bundle),
          null,
          // Layers share the artboard and the view clips to its box.
          clipViewbox: false,
        ),
      ),
    );
    return _ready[id] = SceneArt._(id, {for (final (i, layer) in layers.indexed) layer: pictures[i].picture});
  }
}

/// Draws the scene [id] to cover its box, with [child] standing between the
/// back and front layers. The child is laid out on the artboard
/// ([SceneStage.size]) and scaled and cropped with it, so a cast placed with
/// [SceneStage.place] lines up with the art on any phone. Made for a header
/// about 412 x 300: the cast fits while the box is at least as wide as it is
/// tall. Until the layers are loaded (see [SceneArt.load]), and for an id
/// without art, it shows a plain backdrop. The sky drifts slowly unless the
/// phone asks for less motion.
class SceneView extends StatefulWidget {
  const SceneView({super.key, required this.id, this.child});

  final String id;
  final Widget? child;

  @override
  State<SceneView> createState() => _SceneViewState();
}

class _SceneViewState extends State<SceneView> with SingleTickerProviderStateMixin {
  /// One lap of the sky; slow enough to notice only over a whole dialogue.
  static const _driftLap = Duration(seconds: 150);

  late final AnimationController _drift = AnimationController(vsync: this, duration: _driftLap);
  SceneArt? _art;

  @override
  void initState() {
    super.initState();
    _show(widget.id);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncDrift();
  }

  @override
  void didUpdateWidget(SceneView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.id == oldWidget.id) return;
    _show(widget.id);
    _syncDrift();
  }

  // Runs from initState too, so it must not look anything up in the context;
  // the shared load reads the app's bundle.
  void _show(String id) {
    _art = SceneArt.ready(id);
    if (_art != null || !sceneLayers.containsKey(id)) return;
    SceneArt.load(id).then((art) {
      if (!mounted || widget.id != id) return;
      setState(() => _art = art);
      _syncDrift();
    });
  }

  void _syncDrift() {
    final drifts = _art?[SceneLayer.sky] != null && !MediaQuery.disableAnimationsOf(context);
    if (!drifts) {
      // Holds where it is, so turning motion off never jumps the clouds.
      _drift.stop();
    } else if (!_drift.isAnimating) {
      _drift.repeat();
    }
  }

  @override
  void dispose() {
    _drift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final art = _art;
    final sky = art?[SceneLayer.sky];
    final back = art?[SceneLayer.back];
    final front = art?[SceneLayer.front];
    final child = widget.child;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.hasBoundedWidth ? constraints.maxWidth : SceneStage.size.width;
        final height = constraints.hasBoundedHeight ? constraints.maxHeight : width / SceneStage.size.aspectRatio;
        final box = constraints.constrain(Size(width, height));
        return SizedBox.fromSize(
          size: box,
          child: ClipRect(
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (back == null) const CustomPaint(painter: _PlainPainter()),
                // The sky repaints every frame while it drifts; the boundaries
                // keep that from redrawing anything else.
                if (sky != null)
                  RepaintBoundary(
                    child: CustomPaint(painter: _LayerPainter(sky, drift: _drift)),
                  ),
                if (back != null) RepaintBoundary(child: CustomPaint(painter: _LayerPainter(back))),
                if (child != null)
                  Positioned.fromRect(
                    rect: SceneStage.cover(box),
                    child: FittedBox(
                      child: SizedBox.fromSize(size: SceneStage.size, child: child),
                    ),
                  ),
                if (front != null) RepaintBoundary(child: CustomPaint(painter: _LayerPainter(front))),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Draws one layer's picture to cover the box. With [drift], the layer slides
/// across by that fraction of its width and wraps around, drawn twice to
/// cover the seam.
class _LayerPainter extends CustomPainter {
  _LayerPainter(this.picture, {this.drift}) : super(repaint: drift);

  final ui.Picture picture;
  final Animation<double>? drift;

  @override
  void paint(Canvas canvas, Size size) {
    final art = SceneStage.cover(size);
    canvas.translate(art.left, art.top);
    canvas.scale(art.width / SceneStage.size.width);
    final shift = (drift?.value ?? 0) * SceneStage.size.width;
    if (shift > 0) {
      canvas.save();
      canvas.translate(shift - SceneStage.size.width, 0);
      canvas.drawPicture(picture);
      canvas.restore();
      canvas.translate(shift, 0);
    }
    canvas.drawPicture(picture);
  }

  // Taps go through to the cast, even through the front layer.
  @override
  bool hitTest(Offset position) => false;

  @override
  bool shouldRepaint(_LayerPainter oldDelegate) => oldDelegate.picture != picture || oldDelegate.drift != drift;
}

/// The backdrop for a scene without art, or before its art is loaded: a wall
/// and a floor the cast can stand on.
class _PlainPainter extends CustomPainter {
  const _PlainPainter();

  /// The artboard height where the wall meets the floor.
  static const _floorTop = 232.0;
  static final _wall = Paint()..color = const Color(0xFFE3F6F3);
  static final _floor = Paint()..color = const Color(0xFFF3EADB);

  @override
  void paint(Canvas canvas, Size size) {
    final art = SceneStage.cover(size);
    final floor = art.top + _floorTop * art.height / SceneStage.size.height;
    canvas.drawRect(Rect.fromLTRB(0, 0, size.width, floor), _wall);
    canvas.drawRect(Rect.fromLTRB(0, floor, size.width, size.height), _floor);
  }

  @override
  bool hitTest(Offset position) => false;

  @override
  bool shouldRepaint(_PlainPainter oldDelegate) => false;
}
