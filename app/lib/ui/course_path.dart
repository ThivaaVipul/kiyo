import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'package:kiyo/app/theme.dart';
import 'package:kiyo/ui/course_node.dart';
import 'package:kiyo/ui/kiyo_button.dart';
import 'package:kiyo/ui/ledge.dart';
import 'package:kiyo/ui/whole_word_text.dart';

/// A lesson or a letter set on the course path.
@immutable
class CourseStep {
  const CourseStep({required this.title, this.detail, required this.state, this.letter});

  final String title;

  /// A short second line, such as how many phrases it has.
  final String? detail;
  final CourseNodeState state;

  /// A letter set's first letter, which its node shows in place of the play sign.
  final String? letter;
}

/// The course as a winding trail: nodes swing left and right with their
/// titles beside them, and stepping stones join them, teal where walked.
/// With a [callout], the current lesson moves to the middle and the callout
/// sits under it. Rows grow with their text, so Tamil and large text never
/// clip, and a node's state change plays in place (see [CourseNode]).
class CoursePath extends StatelessWidget {
  const CoursePath({super.key, required this.steps, this.onOpen, this.callout, this.nodeSize = 72});

  final List<CourseStep> steps;

  /// Called with a step's index when its node is tapped; locked nodes ignore taps.
  final ValueChanged<int>? onOpen;
  final Widget? callout;
  final double nodeSize;

  @override
  Widget build(BuildContext context) {
    final current = steps.indexWhere((s) => s.state == CourseNodeState.current);
    final calloutAt = callout != null && current >= 0 ? current : -1;
    final c = KiyoColors.of(context);
    return _PathLayout(
      lanes: [
        for (var i = 0; i < steps.length; i++) i == calloutAt ? _Lane.middle : (i.isEven ? _Lane.left : _Lane.right),
      ],
      walked: [for (final s in steps) s.state != CourseNodeState.locked],
      // Stones stay clear of each face, and of the current lesson's glow.
      clear: [
        for (final s in steps)
          s.state == CourseNodeState.current ? nodeSize * CourseNode.grow * 0.76 : nodeSize / 2 + 6,
      ],
      calloutAt: calloutAt,
      stone: c.ledge,
      walkedStone: c.teal.pale,
      children: [
        for (final (i, step) in steps.indexed) ...[
          CourseNode(
            key: ValueKey(('node', i)),
            state: step.state,
            size: nodeSize,
            letter: step.letter,
            semanticLabel: [step.title, ?step.detail].join('\n'),
            onTap: step.state == CourseNodeState.locked || onOpen == null ? null : () => onOpen!(i),
          ),
          if (i == calloutAt) const SizedBox.shrink() else _StepLabel(step: step, end: i.isOdd),
        ],
        if (calloutAt >= 0) callout!,
      ],
    );
  }
}

class _StepLabel extends StatelessWidget {
  const _StepLabel({required this.step, required this.end});

  final CourseStep step;

  /// Beside a node on the right, so the text hugs the node.
  final bool end;

  @override
  Widget build(BuildContext context) {
    final c = KiyoColors.of(context);
    final text = Theme.of(context).textTheme;
    final locked = step.state == CourseNodeState.locked;
    final color = switch (step.state) {
      CourseNodeState.current => c.coral.ink,
      CourseNodeState.done => c.ink,
      CourseNodeState.locked => c.inkSoft,
    };
    final align = end ? TextAlign.end : TextAlign.start;
    // The node already announces the step.
    return ExcludeSemantics(
      child: Column(
        crossAxisAlignment: end ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          WholeWordText(
            step.title,
            textAlign: align,
            style: text.titleMedium!.copyWith(color: color, fontWeight: locked ? FontWeight.w700 : FontWeight.w800),
          ),
          if (step.detail case final detail?) ...[
            const SizedBox(height: 2),
            WholeWordText(
              detail,
              textAlign: align,
              style: text.bodySmall!.copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ],
      ),
    );
  }
}

/// The current lesson's card, for [CoursePath.callout]: a small [eyebrow]
/// (such as "Lesson 2"), the [title], an optional [detail] and a start button.
class CourseCallout extends StatelessWidget {
  const CourseCallout({
    super.key,
    this.eyebrow,
    required this.title,
    this.detail,
    required this.action,
    required this.onAction,
  });

  final String? eyebrow;
  final String title;
  final String? detail;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final c = KiyoColors.of(context);
    final text = Theme.of(context).textTheme;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Ledge(
          border: c.line,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (eyebrow case final eyebrow?)
                  WholeWordText(eyebrow, style: text.labelLarge!.copyWith(fontSize: 14, color: c.coral.ink)),
                WholeWordText(title, style: text.titleLarge!),
                if (detail case final detail?)
                  WholeWordText(
                    detail,
                    style: text.bodyMedium!.copyWith(fontWeight: FontWeight.w700, color: c.inkSoft),
                  ),
                const SizedBox(height: 14),
                KiyoButton(label: action, tone: KiyoButtonTone.coral, onPressed: onAction),
              ],
            ),
          ),
        ),
        // The tail points up at the node.
        Positioned(
          left: 0,
          right: 0,
          top: -12,
          child: Center(
            child: CustomPaint(
              size: const Size(28, 14),
              painter: _TailPainter(fill: c.surface, line: c.line),
            ),
          ),
        ),
      ],
    );
  }
}

class _TailPainter extends CustomPainter {
  _TailPainter({required this.fill, required this.line});

  final Color fill;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, size.height)
      ..quadraticBezierTo(size.width * 0.36, size.height * 0.4, size.width * 0.5, 0)
      ..quadraticBezierTo(size.width * 0.64, size.height * 0.4, size.width, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = fill);
    canvas.drawPath(
      path,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    // Open the join to the card.
    canvas.drawRect(Rect.fromLTWH(1.2, size.height - 1, size.width - 2.4, 3.2), Paint()..color = fill);
  }

  @override
  bool shouldRepaint(_TailPainter old) => old.fill != fill || old.line != line;
}

/// Where a node sits across the path, as a share of its width.
enum _Lane {
  left(0.27),
  middle(0.5),
  right(0.73);

  const _Lane(this.at);

  final double at;
}

/// Lays out each step's node and label as a row, the callout under its
/// step, and paints the stepping stones between the nodes behind them.
/// Children: node and label for every step, then the callout if any.
class _PathLayout extends MultiChildRenderObjectWidget {
  const _PathLayout({
    required this.lanes,
    required this.walked,
    required this.clear,
    required this.calloutAt,
    required this.stone,
    required this.walkedStone,
    required super.children,
  });

  final List<_Lane> lanes;
  final List<bool> walked;
  final List<double> clear;
  final int calloutAt;
  final Color stone;
  final Color walkedStone;

  @override
  _RenderPath createRenderObject(BuildContext context) => _RenderPath(
    lanes: lanes,
    walked: walked,
    clear: clear,
    calloutAt: calloutAt,
    stone: stone,
    walkedStone: walkedStone,
    textDirection: Directionality.of(context),
  );

  @override
  void updateRenderObject(BuildContext context, _RenderPath renderObject) {
    renderObject
      ..lanes = lanes
      ..walked = walked
      ..clear = clear
      ..calloutAt = calloutAt
      ..stone = stone
      ..walkedStone = walkedStone
      ..textDirection = Directionality.of(context);
  }
}

class _PathParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderPath extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _PathParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _PathParentData> {
  _RenderPath({
    required this._lanes,
    required this._walked,
    required this._clear,
    required this._calloutAt,
    required this._stone,
    required this._walkedStone,
    required this._textDirection,
  });

  static const _rowGap = 34.0;
  static const _labelGap = 14.0;
  static const _calloutGap = 22.0;
  static const _calloutWidth = 320.0;
  static const _stoneRadius = 6.5;
  static const _stoneGap = 19.0;

  List<_Lane> _lanes;
  set lanes(List<_Lane> value) {
    if (listEquals(value, _lanes)) return;
    _lanes = value;
    markNeedsLayout();
  }

  List<bool> _walked;
  set walked(List<bool> value) {
    if (listEquals(value, _walked)) return;
    _walked = value;
    markNeedsPaint();
  }

  List<double> _clear;
  set clear(List<double> value) {
    if (listEquals(value, _clear)) return;
    _clear = value;
    markNeedsPaint();
  }

  int _calloutAt;
  set calloutAt(int value) {
    if (value == _calloutAt) return;
    _calloutAt = value;
    markNeedsLayout();
  }

  Color _stone;
  set stone(Color value) {
    if (value == _stone) return;
    _stone = value;
    markNeedsPaint();
  }

  Color _walkedStone;
  set walkedStone(Color value) {
    if (value == _walkedStone) return;
    _walkedStone = value;
    markNeedsPaint();
  }

  TextDirection _textDirection;
  set textDirection(TextDirection value) {
    if (value == _textDirection) return;
    _textDirection = value;
    markNeedsLayout();
  }

  // From the last layout: node centres and the callout's box.
  final _centers = <Offset>[];
  Rect? _callout;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _PathParentData) child.parentData = _PathParentData();
  }

  @override
  void performLayout() => size = _arrange(constraints, ChildLayoutHelper.layoutChild, place: true);

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _arrange(constraints, ChildLayoutHelper.dryLayoutChild, place: false);

  Size _arrange(BoxConstraints constraints, ChildLayouter layoutChild, {required bool place}) {
    final width = constraints.maxWidth.isFinite ? constraints.maxWidth : _calloutWidth;
    final rtl = _textDirection == TextDirection.rtl;
    if (place) {
      _centers.clear();
      _callout = null;
    }
    // The callout, if any, is the last child, after every step's pair.
    final callout = _calloutAt >= 0 ? lastChild : null;
    var y = 0.0;
    var child = firstChild;
    for (var i = 0; i < _lanes.length && child != null && child != callout; i++) {
      final node = child;
      final label = childAfter(node)!;
      child = childAfter(label);

      final nodeSize = layoutChild(node, BoxConstraints.loose(Size(width, double.infinity)));
      final double share = rtl ? 1 - _lanes[i].at : _lanes[i].at;
      final double cx = (width * share).clamp(
        nodeSize.width / 2,
        math.max(nodeSize.width / 2, width - nodeSize.width / 2),
      );
      final nodeLeft = cx - nodeSize.width / 2;
      // The label takes the wider side of the node.
      final labelOnRight = cx <= width / 2;
      final labelLeft = labelOnRight ? nodeLeft + nodeSize.width + _labelGap : 0.0;
      final labelRight = labelOnRight ? width : nodeLeft - _labelGap;
      final labelSize = layoutChild(label, BoxConstraints(maxWidth: math.max(0.0, labelRight - labelLeft)));
      final row = math.max(nodeSize.height, labelSize.height);
      if (place) {
        (node.parentData! as _PathParentData).offset = Offset(nodeLeft, y + (row - nodeSize.height) / 2);
        final x = labelOnRight ? labelLeft : labelRight - labelSize.width;
        (label.parentData! as _PathParentData).offset = Offset(x, y + (row - labelSize.height) / 2);
        // The face sits half a ledge above the node box's centre.
        _centers.add(Offset(cx, y + row / 2 - CourseNode.currentDepth / 2));
      }
      y += row;

      if (i == _calloutAt && callout != null) {
        y += _calloutGap;
        final size = layoutChild(callout, BoxConstraints(maxWidth: math.min(width, _calloutWidth)));
        final double left = (cx - size.width / 2).clamp(0.0, math.max(0.0, width - size.width));
        if (place) {
          (callout.parentData! as _PathParentData).offset = Offset(left, y);
          _callout = Rect.fromLTWH(left, y, size.width, size.height);
        }
        y += size.height;
      }
      if (i < _lanes.length - 1) y += _rowGap;
    }
    return constraints.constrain(Size(width, y));
  }

  bool _hidden(Offset p) {
    for (final (i, c) in _centers.indexed) {
      if (i < _clear.length && (p - c).distance < _clear[i]) return true;
    }
    return _callout?.inflate(10).contains(p) ?? false;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final canvas = context.canvas;
    final paint = Paint();
    for (var i = 0; i + 1 < _centers.length; i++) {
      final callout = _callout;
      // Below a callout the trail carries on from the card, not from behind it.
      final a = i == _calloutAt && callout != null ? callout.bottomCenter : _centers[i];
      final b = _centers[i + 1];
      paint.color = i + 1 < _walked.length && _walked[i + 1] ? _walkedStone : _stone;
      final bend = (b.dy - a.dy) * 0.55;
      final path = Path()
        ..moveTo(a.dx, a.dy)
        ..cubicTo(a.dx, a.dy + bend, b.dx, b.dy - bend, b.dx, b.dy);
      for (final metric in path.computeMetrics()) {
        final n = (metric.length / _stoneGap).floor();
        for (var k = 1; k < n; k++) {
          final at = metric.getTangentForOffset(metric.length * k / n)!.position;
          if (!_hidden(at)) canvas.drawCircle(offset + at, _stoneRadius, paint);
        }
      }
    }
    defaultPaint(context, offset);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
