import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/ui/whole_word_text.dart';

import 'ui_harness.dart';

void main() {
  setUpAll(loadFonts);

  const style = TextStyle(fontFamily: 'Nunito', fontSize: 20, fontWeight: FontWeight.w800);

  double fontSize(WidgetTester tester, String text) => tester.widget<Text>(find.text(text)).style!.fontSize!;

  testWidgets('a word wider than the line shrinks to fit instead of splitting', (tester) async {
    await showKit(tester, const SizedBox(width: 120, child: WholeWordText(Ta.sorry, style: style)));
    expect(fontSize(tester, Ta.sorry), lessThan(20));
    expect(lineCount(tester, find.text(Ta.sorry)), 1);
  });

  testWidgets('words that fit keep their size and wrap between words', (tester) async {
    await showKit(tester, const SizedBox(width: 160, child: WholeWordText(Ta.numbers, style: style)));
    expect(fontSize(tester, Ta.numbers), 20);
    expect(lineCount(tester, find.text(Ta.numbers)), greaterThan(1));
  });

  testWidgets('allows for the text scale', (tester) async {
    await showKit(tester, const SizedBox(width: 160, child: WholeWordText(Ta.okay, style: style)), textScale: 2);
    expect(fontSize(tester, Ta.okay), lessThan(20));
    expect(lineCount(tester, find.text(Ta.okay)), 1);
    expect(tester.getSize(find.text(Ta.okay)).width, lessThanOrEqualTo(160));
  });

  testWidgets('stops shrinking at its floor', (tester) async {
    await showKit(tester, const SizedBox(width: 20, child: WholeWordText(Ta.sorry, style: style, minScale: 0.6)));
    expect(fontSize(tester, Ta.sorry), closeTo(12, 0.01));
  });
}
