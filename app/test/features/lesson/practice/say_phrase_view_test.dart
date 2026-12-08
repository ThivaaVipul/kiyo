import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/core/speech/speech_check.dart';
import 'package:kiyo/features/lesson/cubit/session_cubit.dart';
import 'package:kiyo/features/lesson/exercises.dart';
import 'package:kiyo/ui/mic_button.dart';

import '../../../support/core_fakes.dart';
import '../../../ui/ui_harness.dart';
import 'practice_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(loadFonts);

  final mic = find.byKey(const ValueKey('mic'));
  final skip = find.byKey(const ValueKey('skip-speaking'));

  /// Opens practice with Speak and check and answers right up to its first Say question.
  Future<(Practice, SayPhrase)> openSay(
    WidgetTester tester,
    FakeSpeechCheck speech, {
    String language = 'en',
    double textScale = 1,
  }) async {
    final practice = Practice(speech: speech);
    await practice.open(tester);
    final say = await practice.reach<SayPhrase>();
    await tester.pumpWidget(practiceScreen(practice.cubit, language: language, textScale: textScale));
    await tester.pump();
    return (practice, say);
  }

  Future<void> tapMic(WidgetTester tester) async {
    await tester.ensureVisible(mic);
    await tester.tap(mic);
    await tester.pumpAndSettle();
  }

  testWidgets('asks to say the phrase, with its meaning and where the voice goes until the microphone is allowed', (
    tester,
  ) async {
    final l = wordsIn('en');
    final (_, say) = await openSay(tester, FakeSpeechCheck(allow: false));
    expect(find.text(l.practiceSay), findsOneWidget);
    expect(find.text(say.phrase.si, findRichText: true), findsWidgets);
    expect(find.text(say.phrase.meaning.en, findRichText: true), findsOneWidget);
    expect(find.bySemanticsLabel(l.practiceSayTap), findsOneWidget);
    expect(find.text(l.practiceSayGoogle, findRichText: true), findsOneWidget);
    expect(skip, findsOneWidget);
    expect(checkButton(tester), isNull);

    final (_, again) = await openSay(tester, FakeSpeechCheck());
    expect(again.phrase, say.phrase);
    expect(find.text(l.practiceSayGoogle, findRichText: true), findsNothing);
  });

  testWidgets('listens on a tap, stops on the next, and a right try gives the verdict', (tester) async {
    final l = wordsIn('en');
    final speech = FakeSpeechCheck(hold: true);
    final (practice, say) = await openSay(tester, speech);
    speech.hearings.add(Heard([say.phrase.si]));
    await tester.tap(mic);
    await tester.pump();
    expect(practice.state.listening, isTrue);
    expect(tester.widget<MicButton>(find.byType(MicButton)).listening, isTrue);
    expect(find.bySemanticsLabel(l.practiceSayStop), findsOneWidget);
    expect(find.text(l.practiceSayListening, findRichText: true), findsOneWidget);
    await tapMic(tester);
    expect(speech.stops, 1);
    expect(verdict(tester)?.right, isTrue);
    expect(verdict(tester)?.title, l.practiceRight);
    expect(skip, findsNothing);
  });

  testWidgets('a miss asks again, and after the last one the verdict keeps it calm', (tester) async {
    final l = wordsIn('en');
    final speech = FakeSpeechCheck(
      hearings: [
        for (var i = 0; i < SessionCubit.sayTries; i++) const Heard(['x']),
      ],
    );
    await openSay(tester, speech);
    await tapMic(tester);
    expect(find.text(l.practiceSayAgain, findRichText: true), findsOneWidget);
    expect(find.text(l.practiceSayHeard('x'), findRichText: true), findsOneWidget);
    expect(verdict(tester), isNull);
    for (var i = 1; i < SessionCubit.sayTries; i++) {
      await tapMic(tester);
    }
    expect(verdict(tester)?.right, isFalse);
    expect(verdict(tester)?.title, l.practiceSayMissed);
  });

  testWidgets('says when nothing was heard', (tester) async {
    final l = wordsIn('en');
    await openSay(tester, FakeSpeechCheck(hearings: [const HeardNothing()]));
    await tapMic(tester);
    expect(find.text(l.practiceSayNothing, findRichText: true), findsOneWidget);
    expect(find.byKey(const ValueKey('say-heard')), findsNothing);
  });

  testWidgets("can't speak now moves on to a question that isn't said", (tester) async {
    final (practice, _) = await openSay(tester, FakeSpeechCheck());
    final at = practice.state.exercise;
    await tester.ensureVisible(skip);
    await tester.tap(skip);
    await tester.pumpAndSettle();
    expect(practice.state.speakEnd, SpeakEnd.skipped);
    if (practice.state.stage == SessionStage.practice) {
      expect(practice.state.exercise, greaterThan(at));
      expect(practice.state.current, isNot(isA<SayPhrase>()));
    }
  });

  for (final language in ['ta', 'en']) {
    testWidgets('fits at double text size in $language, listening and after a miss', (tester) async {
      final speech = FakeSpeechCheck(
        allow: false,
        hearings: [
          // What a learner's miss may come back as: Sinhala, and longer than the phrase.
          const Heard([
            '\u0db8\u0da7 \u0dad\u0dda \u0d91\u0d9a\u0d9a\u0dca \u0daf\u0dd9\u0db1\u0dca\u0db1 \u0d9a\u0ddc\u0dc4\u0dd9\u0daf',
          ]),
        ],
        hold: true,
      );
      await openSay(tester, speech, language: language, textScale: 2);
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(mic);
      await tester.tap(mic);
      await tester.pump();
      expect(tester.takeException(), isNull);
      speech.finish();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text(wordsIn(language).practiceSayAgain, findRichText: true), findsOneWidget);
      expect(find.byKey(const ValueKey('say-heard')), findsOneWidget);
    });
  }
}
