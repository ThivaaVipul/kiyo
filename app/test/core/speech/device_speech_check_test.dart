import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/core/speech/device_speech_check.dart';
import 'package:kiyo/core/speech/speech_check.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../support/fakes.dart';

SpeechRecognitionResult _result(List<String> words, {bool last = true}) => SpeechRecognitionResult.init([
  for (final w in words) SpeechRecognitionWords(w, null, 0.9),
], last ? ResultType.finalResult : ResultType.partial);

void main() {
  group('an error means', () {
    test('offline when the recognizer or its service can\'t be reached', () {
      for (final error in [
        'error_network',
        'error_network_timeout',
        'error_server',
        'error_server_disconnected',
        'error_too_many_requests',
      ]) {
        expect(hearingOf(error), const SpeechOffline(), reason: error);
      }
    });

    test('denied when the microphone is refused, unavailable when Sinhala is', () {
      expect(hearingOf('error_permission'), const SpeechDenied());
      expect(hearingOf('error_language_not_supported'), const SpeechUnavailable());
      expect(hearingOf('error_language_unavailable'), const SpeechUnavailable());
    });

    test('heard nothing for anything worth another try', () {
      for (final error in [
        'error_no_match',
        'error_speech_timeout',
        'error_busy',
        'error_client',
        'error_audio_error',
        'error_unknown (42)',
      ]) {
        expect(hearingOf(error), const HeardNothing(), reason: error);
      }
    });
  });

  test('loudness spans Android\'s dB range from silence to speaking up', () {
    expect(loudness(-2), 0);
    expect(loudness(4), closeTo(0.5, 1e-9));
    expect(loudness(10), 1);
    expect(loudness(-10), 0);
    expect(loudness(20), 1);
  });

  group('a try', () {
    test('gives the final result\'s guesses, best first, ignoring partial ones and empty guesses', () async {
      final attempt = SpeechTry()
        ..result(_result(['partial'], last: false))
        ..result(_result(['one', ' ', 'two']));
      expect(await attempt.hearing, const Heard(['one', 'two']));
    });

    test('heard nothing when the final result is empty', () async {
      final attempt = SpeechTry()..result(_result(['']));
      expect(await attempt.hearing, const HeardNothing());
    });

    test('ends at its first event: an error before a result wins', () async {
      final attempt = SpeechTry()
        ..error(SpeechRecognitionError('error_network', true))
        ..result(_result(['late']));
      expect(await attempt.hearing, const SpeechOffline());
    });

    // In a widget test, so the grace timer runs on the test's clock.
    testWidgets('done without a result is heard nothing after a short grace, unless a result comes in it', (
      tester,
    ) async {
      Hearing? heard;
      final attempt = SpeechTry()..status(SpeechToText.doneStatus);
      unawaited(attempt.hearing.then((h) => heard = h));
      await tester.pump(SpeechTry.grace - const Duration(milliseconds: 1));
      expect(heard, isNull);
      await tester.pump(const Duration(milliseconds: 1));
      expect(heard, const HeardNothing());

      Hearing? late;
      final second = SpeechTry()
        ..status(SpeechToText.doneStatus)
        ..result(_result(['words']));
      unawaited(second.hearing.then((h) => late = h));
      await tester.pump(SpeechTry.grace * 2);
      expect(late, const Heard(['words']));
    });

    test('passes the voice on as loudness', () {
      final levels = <double>[];
      SpeechTry(onLevel: levels.add)
        ..level(-2)
        ..level(10);
      expect(levels, [0, 1]);
    });
  });

  group('the device check', () {
    test('is offered while Speaking practice is on and the phone is online', () async {
      final settings = FakeSettingsStore();
      var online = true;
      final speech = DeviceSpeechCheck(
        settings: settings,
        engine: SpeechToText.withMethodChannel(),
        online: () async => online,
      );
      expect(await speech.offered(), isTrue);
      online = false;
      expect(await speech.offered(), isFalse);
      online = true;
      await speech.turnOff();
      expect(settings.speaking, isFalse);
      expect(await speech.offered(), isFalse);
    });
  });
}
