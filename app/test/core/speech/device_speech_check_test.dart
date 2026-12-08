import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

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

    test("unavailable when the recognizer can't check Sinhala, or its own microphone is off", () {
      for (final error in ['error_permission', 'error_language_not_supported', 'error_language_unavailable']) {
        expect(hearingOf(error), const SpeechUnavailable(), reason: error);
      }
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
    test(
      "gives the final result's guesses, best first, then the words heard on the way, without blanks or repeats",
      () async {
        final attempt = SpeechTry()
          ..result(_result(['on the way'], last: false))
          ..result(_result(['one', ' ', 'two', 'on the way']));
        expect(await attempt.hearing, const Heard(['one', 'two', 'on the way']));
      },
    );

    test('an empty final result gives the words heard on the way, or nothing', () async {
      expect(await (SpeechTry()..result(_result(['']))).hearing, const HeardNothing());
      final attempt = SpeechTry()
        ..result(_result(['so far'], last: false))
        ..result(_result(['']));
      expect(await attempt.hearing, const Heard(['so far']));
    });

    test('ends at its first event: an error before a result wins', () async {
      final attempt = SpeechTry()
        ..error(SpeechRecognitionError('error_network', true))
        ..result(_result(['late']));
      expect(await attempt.hearing, const SpeechOffline());
    });

    test('an error after words were heard judges those words', () async {
      for (final error in ['error_no_match', 'error_network']) {
        final attempt = SpeechTry()
          ..result(_result(['so far'], last: false))
          ..error(SpeechRecognitionError(error, true));
        expect(await attempt.hearing, const Heard(['so far']), reason: error);
      }
    });

    // In widget tests, so the wait runs on the test's clock.
    testWidgets('done waits for the answer, then gives the words heard on the way, or nothing', (tester) async {
      SpeechTry finished() => SpeechTry()
        ..status(SpeechToText.listeningStatus)
        ..status(SpeechToText.doneStatus);

      Hearing? quiet;
      unawaited(finished().hearing.then((h) => quiet = h));
      await tester.pump(SpeechTry.answerWait - const Duration(milliseconds: 1));
      expect(quiet, isNull);
      await tester.pump(const Duration(milliseconds: 1));
      expect(quiet, const HeardNothing());

      Hearing? late;
      final answered = finished();
      unawaited(answered.hearing.then((h) => late = h));
      await tester.pump(SpeechTry.answerWait - const Duration(milliseconds: 100));
      answered.result(_result(['words']));
      await tester.pump();
      expect(late, const Heard(['words']));

      Hearing? cut;
      final partial = SpeechTry()
        ..status(SpeechToText.listeningStatus)
        ..result(_result(['so far'], last: false))
        ..status(SpeechToText.doneStatus);
      unawaited(partial.hearing.then((h) => cut = h));
      await tester.pump(SpeechTry.answerWait);
      expect(cut, const Heard(['so far']));
    });

    testWidgets("a done before the try's own listening is the last try's, so this one keeps waiting", (tester) async {
      Hearing? heard;
      final attempt = SpeechTry()..status(SpeechToText.doneStatus);
      unawaited(attempt.hearing.then((h) => heard = h));
      await tester.pump(SpeechTry.answerWait * 2);
      expect(heard, isNull);
      attempt.result(_result(['words']));
      await tester.pump();
      expect(heard, const Heard(['words']));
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

    test('counts the phone online unless the lookup fails: a slow answer is online', () async {
      expect(await lookupOnline(lookup: (_) async => [InternetAddress.loopbackIPv4]), isTrue);
      expect(await lookupOnline(lookup: (_) async => <InternetAddress>[]), isFalse);
      expect(await lookupOnline(lookup: (_) async => throw const SocketException('no network')), isFalse);
      final never = Completer<List<InternetAddress>>();
      expect(await lookupOnline(lookup: (_) => never.future, wait: const Duration(milliseconds: 10)), isTrue);
    });
  });

  group('listening through the plugin', () {
    const channel = MethodChannel('plugin.csdcorp.com/speech_to_text');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    late List<MethodCall> calls;

    setUp(() {
      calls = [];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return switch (call.method) {
          'initialize' || 'listen' || 'has_permission' => true,
          _ => null,
        };
      });
    });

    tearDown(() => messenger.setMockMethodCallHandler(channel, null));

    /// Sends one of the plugin's callbacks, as its Android side does.
    Future<void> send(String method, String arguments) => messenger.handlePlatformMessage(
      channel.name,
      channel.codec.encodeMethodCall(MethodCall(method, arguments)),
      (_) {},
    );

    String said(List<String> words, {bool last = true}) => jsonEncode({
      'alternates': [
        for (final w in words) {'recognizedWords': w, 'confidence': 0.9},
      ],
      'resultType': (last ? ResultType.finalResult : ResultType.partial).value,
    });

    testWidgets('listens with no pause limit and takes an answer that comes after done', (tester) async {
      final engine = SpeechToText.withMethodChannel();
      final speech = DeviceSpeechCheck(settings: FakeSettingsStore(), engine: engine, online: () async => true);
      Hearing? heard;
      unawaited(speech.listen().then((h) => heard = h));
      await tester.pump();
      expect([for (final call in calls) call.method], ['initialize', 'listen']);
      final options = calls.last.arguments as Map;
      expect(options['localeId'], DeviceSpeechCheck.locale);
      expect(options['pauseFor'], isNull);
      expect(options['listenFor'], DeviceSpeechCheck.listenFor.inMilliseconds);

      await send('notifyStatus', SpeechToText.listeningStatus);
      await send('notifyStatus', SpeechToText.notListeningStatus);
      await send('notifyStatus', 'doneNoResult');
      await tester.pump(const Duration(seconds: 1));
      expect(heard, isNull, reason: 'the answer comes over the network after done');
      await send('textRecognition', said(['words']));
      await tester.pump();
      expect(heard, const Heard(['words']));
      await engine.cancel();
    });

    testWidgets('a quick next try cancels the last one, still winding down, and waits for it to let go', (
      tester,
    ) async {
      final engine = SpeechToText.withMethodChannel();
      final speech = DeviceSpeechCheck(settings: FakeSettingsStore(), engine: engine, online: () async => true);
      Hearing? first;
      unawaited(speech.listen().then((h) => first = h));
      await tester.pump();
      await send('notifyStatus', SpeechToText.listeningStatus);
      await send('textRecognition', said(['words']));
      await tester.pump();
      expect(first, const Heard(['words']));

      unawaited(speech.listen());
      await tester.pump();
      expect([for (final call in calls) call.method], ['initialize', 'listen', 'cancel']);
      await tester.pump(DeviceSpeechCheck.settle);
      expect(calls.last.method, 'listen');
      await speech.cancel();
    });

    testWidgets("judges the words heard on the way when Google can't match the end", (tester) async {
      final engine = SpeechToText.withMethodChannel();
      final speech = DeviceSpeechCheck(settings: FakeSettingsStore(), engine: engine, online: () async => true);
      Hearing? heard;
      unawaited(speech.listen().then((h) => heard = h));
      await tester.pump();
      await send('notifyStatus', SpeechToText.listeningStatus);
      await send('textRecognition', said(['so far'], last: false));
      await send('notifyError', jsonEncode({'errorMsg': 'error_no_match', 'permanent': true}));
      await tester.pump();
      expect(heard, const Heard(['so far']));
      await engine.cancel();
    });
  });
}
