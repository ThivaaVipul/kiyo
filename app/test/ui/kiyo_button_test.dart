import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/ui/kiyo_button.dart';

import 'ui_harness.dart';

void main() {
  setUpAll(loadFonts);

  testWidgets('shows its label and reports a tap', (tester) async {
    var taps = 0;
    await showKit(tester, KiyoButton(label: Ta.continueLabel, onPressed: () => taps++));
    expect(find.text(Ta.continueLabel), findsOneWidget);
    await tester.tap(find.byType(KiyoButton));
    await tester.pumpAndSettle();
    expect(taps, 1);
  });

  testWidgets('every tone takes taps', (tester) async {
    final taps = <KiyoButtonTone>[];
    await showKit(
      tester,
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final tone in KiyoButtonTone.values)
            KiyoButton(key: ValueKey(tone), label: tone.name, tone: tone, onPressed: () => taps.add(tone)),
        ],
      ),
    );
    for (final tone in KiyoButtonTone.values) {
      await tester.tap(find.byKey(ValueKey(tone)));
      await tester.pumpAndSettle();
    }
    expect(taps, KiyoButtonTone.values);
  });

  testWidgets('without onPressed it ignores taps and says it is off', (tester) async {
    final semantics = tester.ensureSemantics();
    await showKit(tester, const KiyoButton(label: Ta.continueLabel, onPressed: null));
    await tester.tap(find.byType(KiyoButton), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.byType(KiyoButton)),
      isSemantics(label: Ta.continueLabel, isButton: true, hasEnabledState: true, isEnabled: false),
    );
    semantics.dispose();
  });

  testWidgets('hugs its label when it does not expand', (tester) async {
    await showKit(tester, KiyoButton(label: Ta.start, expand: false, onPressed: () {}));
    expect(tester.getSize(find.byType(KiyoButton)).width, lessThan(smallPhone.width - 40));
  });

  testWidgets('Tamil at text scale 2, two to a row: fits and never splits a word', (tester) async {
    await showKit(
      tester,
      Row(
        children: [
          Expanded(
            child: KiyoButton(label: Ta.okay, tone: KiyoButtonTone.plain, onPressed: () {}),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: KiyoButton(label: Ta.continueLabel, onPressed: () {}),
          ),
        ],
      ),
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
    expect(lineCount(tester, find.text(Ta.okay)), 1);
    expect(lineCount(tester, find.text(Ta.continueLabel)), 1);
  });
}
