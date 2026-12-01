// Renders the UI kit for checking by eye: a sheet of every widget and state
// (light, dark, and Tamil at text scale 2) and a frame strip of each UI
// motion, into test_preview/out/ui/. Not part of the test suite. From app/:
//   flutter test test/ui/render_ui_frames.dart
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/app/theme.dart';
import 'package:kiyo/ui/answer_choice.dart';
import 'package:kiyo/ui/celebration_burst.dart';
import 'package:kiyo/ui/course_node.dart';
import 'package:kiyo/ui/course_path.dart';
import 'package:kiyo/ui/feedback_panel.dart';
import 'package:kiyo/ui/kiyo_button.dart';
import 'package:kiyo/ui/lesson_progress_bar.dart';
import 'package:kiyo/ui/streak_flame.dart';

import '../test/support/art_harness.dart';
import '../test/ui/ui_harness.dart';

const _out = 'test_preview/out/ui';

/// One captured frame and its caption.
typedef _Frame = (String, ui.Image);

Future<ui.Image> _capture(WidgetTester tester, {double ratio = pixelRatio}) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(captureKey));
  return (await tester.runAsync(() => boundary.toImage(pixelRatio: ratio)))!;
}

Future<void> _writePng(WidgetTester tester, ui.Image image, String path) async {
  await tester.runAsync(() async {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File(path)..parent.createSync(recursive: true);
    await file.writeAsBytes(data!.buffer.asUint8List());
  });
}

/// Lays [frames] out in a grid with their captions and writes it to [name].png.
Future<void> _writeStrip(WidgetTester tester, String name, List<_Frame> frames, {int columns = 6}) async {
  final w = frames.first.$2.width.toDouble();
  final h = frames.first.$2.height.toDouble();
  const pad = 12.0;
  const caption = 40.0;
  final cols = math.min(columns, frames.length);
  final rows = (frames.length / cols).ceil();
  final size = Size(pad + cols * (w + pad), pad + rows * (h + caption + pad));
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFEFE5D4));
  for (final (i, (text, image)) in frames.indexed) {
    final x = pad + (i % cols) * (w + pad);
    final y = pad + (i ~/ cols) * (h + caption + pad);
    canvas.drawImage(image, Offset(x, y), Paint());
    final paragraph =
        (ui.ParagraphBuilder(ui.ParagraphStyle(fontFamily: 'Nunito', fontSize: 22, textAlign: TextAlign.center))
              ..pushStyle(ui.TextStyle(color: const Color(0xFF1B2E35), fontWeight: FontWeight.w800))
              ..addText(text))
            .build()
          ..layout(ui.ParagraphConstraints(width: w));
    canvas.drawParagraph(paragraph, Offset(x, y + h + 6));
  }
  final picture = recorder.endRecording();
  final sheet = (await tester.runAsync(() => picture.toImage(size.width.round(), size.height.round())))!;
  await _writePng(tester, sheet, '$_out/$name.png');
  sheet.dispose();
  for (final (_, image) in frames) {
    image.dispose();
  }
}

/// Plays a motion on a fixed 30 fps clock and captures [keep] frames. [act]
/// runs before frame [at]; frame numbers count from the first pump.
Future<List<_Frame>> _play(
  WidgetTester tester, {
  required int frames,
  required Set<int> keep,
  Map<int, Future<void> Function()> act = const {},
  double ratio = pixelRatio,
}) async {
  final shots = <_Frame>[];
  var elapsed = Duration.zero;
  for (var i = 0; i < frames; i++) {
    await act[i]?.call();
    final target = frameTime(i + 1);
    await tester.pump(target - elapsed);
    elapsed = target;
    if (!keep.contains(i)) continue;
    final ms = (frameTime(i).inMicroseconds / 1000).round();
    shots.add(('$ms ms', await _capture(tester, ratio: ratio)));
  }
  return shots;
}

Set<int> _every(int step, int count, {int from = 0}) => {for (var i = from; i < count; i += step) i};

/// A tiny host whose state a motion strip changes mid-play.
class _Switch<T> extends StatefulWidget {
  const _Switch({required this.initial, required this.builder, required this.controller});

  final T initial;
  final Widget Function(T value) builder;
  final _SwitchController<T> controller;

  @override
  State<_Switch<T>> createState() => _SwitchState<T>();
}

class _SwitchController<T> {
  _SwitchState<T>? _state;

  void set(T value) => _state!._set(value);
}

class _SwitchState<T> extends State<_Switch<T>> {
  late T _value = widget.initial;

  @override
  void initState() {
    super.initState();
    widget.controller._state = this;
  }

  void _set(T value) => setState(() => _value = value);

  @override
  Widget build(BuildContext context) => widget.builder(_value);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(loadFonts);

  Future<void> sheet(WidgetTester tester, String name, {bool dark = false, double textScale = 1}) async {
    usePhone(tester, Size(412, textScale > 1 ? 4600 : 2560));
    await tester.pumpWidget(
      onPage(
        const _Sheet(),
        dark: dark,
        textScale: textScale,
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
        alignment: Alignment.topCenter,
      ),
    );
    // Hold the press on the pressed sample, and freeze the confetti mid-air.
    final finger = await tester.startGesture(tester.getCenter(find.byKey(const ValueKey('pressed'))));
    await tester.pump(const Duration(milliseconds: 120));
    await tester.pump(const Duration(milliseconds: 500));
    final image = await _capture(tester);
    await _writePng(tester, image, '$_out/$name.png');
    image.dispose();
    await finger.up();
    await tester.pumpAndSettle();
  }

  testWidgets('sheet, light', (t) => sheet(t, 'sheet_light'));
  testWidgets('sheet, dark', (t) => sheet(t, 'sheet_dark', dark: true));
  testWidgets('sheet, Tamil at text scale 2', (t) => sheet(t, 'sheet_large_text', textScale: 2));

  testWidgets('press', (tester) async {
    usePhone(tester, const Size(300, 110));
    await tester.pumpWidget(
      onPage(
        KiyoButton(label: Ta.continueLabel, onPressed: () {}),
        padding: const EdgeInsets.all(20),
      ),
    );
    TestGesture? finger;
    final shots = await _play(
      tester,
      frames: 18,
      keep: _every(1, 18),
      act: {
        2: () async => finger = await tester.startGesture(tester.getCenter(find.byType(KiyoButton))),
        6: () async => finger!.up(),
      },
    );
    await _writeStrip(tester, 'press', shots);
  });

  Widget choices(AnswerState left, AnswerState right) => Row(
    children: [
      Expanded(
        child: AnswerChoice(label: Ta.hello, state: left),
      ),
      const SizedBox(width: 14),
      Expanded(
        child: AnswerChoice(label: Ta.thanks, state: right),
      ),
    ],
  );

  testWidgets('right', (tester) async {
    usePhone(tester, const Size(412, 150));
    final control = _SwitchController<AnswerState>();
    await tester.pumpWidget(
      onPage(
        _Switch(initial: AnswerState.idle, controller: control, builder: (s) => choices(s, AnswerState.idle)),
        padding: const EdgeInsets.fromLTRB(20, 34, 20, 20),
      ),
    );
    final shots = await _play(
      tester,
      frames: 24,
      keep: {0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 16, 18, 21},
      act: {1: () async => control.set(AnswerState.right)},
    );
    await _writeStrip(tester, 'right', shots);
  });

  testWidgets('wrong', (tester) async {
    usePhone(tester, const Size(412, 150));
    final control = _SwitchController<AnswerState>();
    await tester.pumpWidget(
      onPage(
        _Switch(initial: AnswerState.idle, controller: control, builder: (s) => choices(AnswerState.idle, s)),
        padding: const EdgeInsets.fromLTRB(20, 34, 20, 20),
      ),
    );
    final shots = await _play(
      tester,
      frames: 18,
      keep: _every(1, 18),
      act: {1: () async => control.set(AnswerState.wrong)},
    );
    await _writeStrip(tester, 'wrong', shots);
  });

  testWidgets('progress', (tester) async {
    usePhone(tester, const Size(360, 56));
    final control = _SwitchController<double>();
    await tester.pumpWidget(
      onPage(
        _Switch(
          initial: 0.4,
          controller: control,
          builder: (v) => LessonProgressBar(value: v),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20),
      ),
    );
    final shots = await _play(tester, frames: 40, keep: _every(2, 40), act: {1: () async => control.set(0.6)});
    await _writeStrip(tester, 'progress', shots, columns: 2);
  });

  testWidgets('streak', (tester) async {
    usePhone(tester, const Size(220, 110));
    final control = _SwitchController<int>();
    await tester.pumpWidget(
      onPage(
        _Switch(
          initial: 3,
          controller: control,
          builder: (n) => StreakFlame(count: n, size: 44, label: Ta.days),
        ),
        padding: const EdgeInsets.all(16),
      ),
    );
    final shots = await _play(tester, frames: 34, keep: _every(2, 34), act: {1: () async => control.set(4)});
    await _writeStrip(tester, 'streak', shots);
  });

  testWidgets('unlock', (tester) async {
    usePhone(tester, const Size(200, 200));
    final control = _SwitchController<CourseNodeState>();
    await tester.pumpWidget(
      onPage(
        _Switch(
          initial: CourseNodeState.locked,
          controller: control,
          builder: (s) => CourseNode(state: s),
        ),
        padding: EdgeInsets.zero,
      ),
    );
    final shots = await _play(
      tester,
      frames: 44,
      keep: _every(2, 44),
      act: {1: () async => control.set(CourseNodeState.current)},
    );
    await _writeStrip(tester, 'unlock', shots);
  });

  Future<void> panel(WidgetTester tester, String name, {required bool right}) async {
    usePhone(tester, const Size(412, 330));
    await tester.pumpWidget(
      onPage(
        FeedbackPanel(
          right: right,
          title: right ? Ta.right : Ta.wrong,
          line: right ? Ta.helloLine : '${Ta.rightAnswer}: ${Ta.hello}',
          continueLabel: Ta.continueLabel,
          onContinue: () {},
        ),
        padding: EdgeInsets.zero,
        alignment: Alignment.bottomCenter,
      ),
    );
    final shots = await _play(tester, frames: 34, keep: _every(2, 34), ratio: 1.5);
    await _writeStrip(tester, name, shots);
  }

  testWidgets('panel, right', (t) => panel(t, 'panel_right', right: true));
  testWidgets('panel, wrong', (t) => panel(t, 'panel_wrong', right: false));

  testWidgets('celebration', (tester) async {
    usePhone(tester, const Size(300, 520));
    await tester.pumpWidget(
      onPage(const CelebrationBurst(seed: 3, origin: Alignment(0, 0.45)), padding: EdgeInsets.zero),
    );
    final shots = await _play(tester, frames: 66, keep: _every(4, 66), ratio: 1);
    await _writeStrip(tester, 'celebration', shots);
  });

  // The whole answer on a lesson screen: the press, then every widget's
  // beat on its default delay, as the lesson player will use them.
  for (final (name, pick) in [('flow_right', 2), ('flow_wrong', 1)]) {
    testWidgets('lesson flow, ${name.split('_').last} answer', (tester) async {
      usePhone(tester, const Size(412, 700));
      await tester.pumpWidget(onPage(const _Flow(), padding: EdgeInsets.zero));
      TestGesture? finger;
      const keep = {8, 12, 15, 17, 19, 22, 25, 29, 33, 38, 45, 70};
      final shots = await _play(
        tester,
        frames: 72,
        keep: keep,
        ratio: 1.5,
        act: {
          10: () async => finger = await tester.startGesture(tester.getCenter(find.byType(AnswerChoice).at(pick))),
          13: () async => finger!.up(),
        },
      );
      await _writeStrip(tester, name, shots);
    });
  }
}

/// A bare lesson screen built from the kit: the bar, a prompt, four answers,
/// and the verdict once one is picked.
class _Flow extends StatefulWidget {
  const _Flow();

  @override
  State<_Flow> createState() => _FlowState();
}

class _FlowState extends State<_Flow> {
  static const _answers = [Ta.thanks, Ta.sorry, Ta.hello, Ta.okay];
  static const _right = 2;
  int? _picked;

  AnswerState _state(int i) {
    if (_picked == null) return AnswerState.idle;
    if (i == _right) return AnswerState.right;
    return i == _picked ? AnswerState.wrong : AnswerState.idle;
  }

  @override
  Widget build(BuildContext context) {
    final picked = _picked;
    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LessonProgressBar(value: picked == _right ? 0.64 : 0.55),
              const SizedBox(height: 40),
              Text(Ta.howAreYou, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 40),
              for (final row in [0, 2])
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Row(
                    children: [
                      for (final i in [row, row + 1]) ...[
                        if (i.isOdd) const SizedBox(width: 12),
                        Expanded(
                          child: AnswerChoice(
                            label: _answers[i],
                            state: _state(i),
                            // After a wrong pick the right answer shows calmly.
                            celebrate: i == picked,
                            onTap: picked == null ? () => setState(() => _picked = i) : null,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
        if (picked != null)
          Align(
            alignment: Alignment.bottomCenter,
            child: FeedbackPanel(
              right: picked == _right,
              title: picked == _right ? Ta.right : Ta.wrong,
              line: picked == _right ? Ta.helloLine : '${Ta.rightAnswer}: ${Ta.hello}',
              continueLabel: Ta.continueLabel,
              onContinue: () {},
            ),
          ),
      ],
    );
  }
}

/// Every widget of the kit in each of its states, for one look at a glance.
class _Sheet extends StatelessWidget {
  const _Sheet();

  @override
  Widget build(BuildContext context) {
    final c = KiyoColors.of(context);
    final text = Theme.of(context).textTheme;
    Widget heading(String s) => Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 12),
      child: Text(s, style: text.labelLarge!.copyWith(color: c.inkSoft)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        heading('KiyoButton'),
        KiyoButton(label: Ta.continueLabel, onPressed: () {}),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: KiyoButton(label: Ta.start, tone: KiyoButtonTone.coral, onPressed: () {}),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: KiyoButton(
                key: const ValueKey('pressed'),
                label: Ta.start,
                tone: KiyoButtonTone.coral,
                onPressed: () {},
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: KiyoButton(label: Ta.okay, tone: KiyoButtonTone.plain, onPressed: () {}),
            ),
            const SizedBox(width: 12),
            const Expanded(child: KiyoButton(label: Ta.continueLabel, onPressed: null)),
          ],
        ),
        heading('AnswerChoice'),
        const Row(
          children: [
            Expanded(child: AnswerChoice(label: Ta.thanks)),
            SizedBox(width: 12),
            Expanded(
              child: AnswerChoice(label: Ta.sorry, state: AnswerState.selected),
            ),
          ],
        ),
        const SizedBox(height: 14),
        const Row(
          children: [
            Expanded(
              child: AnswerChoice(label: Ta.hello, state: AnswerState.right),
            ),
            SizedBox(width: 12),
            Expanded(
              child: AnswerChoice(label: Ta.okay, state: AnswerState.wrong),
            ),
          ],
        ),
        heading('LessonProgressBar'),
        const LessonProgressBar(value: 0),
        const SizedBox(height: 10),
        const LessonProgressBar(value: 0.35),
        const SizedBox(height: 10),
        const LessonProgressBar(value: 1),
        heading('StreakFlame'),
        const Wrap(
          spacing: 28,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            StreakFlame(count: 3),
            StreakFlame(count: 12, size: 44, label: Ta.days),
            StreakFlame(count: 0, lit: false),
          ],
        ),
        heading('CourseNode'),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            CourseNode(state: CourseNodeState.done, onTap: () {}),
            CourseNode(state: CourseNodeState.current, onTap: () {}),
            const CourseNode(state: CourseNodeState.locked),
          ],
        ),
        heading('CoursePath'),
        CoursePath(
          onOpen: (_) {},
          steps: [
            CourseStep(title: Ta.firstWords, detail: Ta.phrases(9), state: CourseNodeState.done),
            CourseStep(title: Ta.aboutMe, detail: Ta.phrases(9), state: CourseNodeState.current),
            const CourseStep(title: Ta.numbers, state: CourseNodeState.locked),
            const CourseStep(title: Ta.money, state: CourseNodeState.locked),
          ],
          callout: CourseCallout(
            eyebrow: Ta.lesson2,
            title: Ta.aboutMe,
            detail: Ta.phrases(9),
            action: Ta.start,
            onAction: () {},
          ),
        ),
        heading('FeedbackPanel'),
        FeedbackPanel(
          right: true,
          title: Ta.right,
          line: Ta.helloLine,
          continueLabel: Ta.continueLabel,
          onContinue: () {},
          delay: Duration.zero,
        ),
        const SizedBox(height: 70),
        FeedbackPanel(
          right: false,
          title: Ta.wrong,
          line: '${Ta.rightAnswer}: ${Ta.hello}',
          continueLabel: Ta.continueLabel,
          onContinue: () {},
          delay: Duration.zero,
        ),
        heading('CelebrationBurst'),
        const SizedBox(height: 260, child: CelebrationBurst(seed: 4, origin: Alignment(0, 0.6), spread: 300)),
      ],
    );
  }
}
