import 'dart:async';
import 'dart:io';

import 'package:kiyo/core/settings/settings_store.dart';
import 'package:kiyo/core/speech/speech_check.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Speak and check through Android's speech recognizer (Google's on most phones), by the speech_to_text plugin.
class DeviceSpeechCheck implements SpeechCheck {
  DeviceSpeechCheck({required this._settings, SpeechToText? engine, Future<bool> Function()? online})
    : _engine = engine ?? SpeechToText(),
      _online = online ?? lookupOnline;

  /// Sinhala as spoken in Sri Lanka.
  static const locale = 'si-LK';

  /// The longest a try listens, and the pause that ends it.
  static const listenFor = Duration(seconds: 8);
  static const pauseFor = Duration(seconds: 3);

  /// A try that the plugin never ends (no result, error or status) gives up after this.
  static const giveUp = Duration(seconds: 14);

  final SettingsStore _settings;
  final SpeechToText _engine;
  final Future<bool> Function() _online;
  SpeechTry? _try;

  @override
  Future<bool> offered() async => _settings.speaking && await _online();

  @override
  Future<bool> allowed() async {
    try {
      return await _engine.hasPermission;
    } on Exception {
      return false;
    }
  }

  @override
  Future<Hearing> listen({void Function(double level)? onLevel}) async {
    if (await _ready() case final refused?) return refused;
    final attempt = SpeechTry(onLevel: onLevel);
    _try = attempt;
    // The plugin keeps one pair of listeners; each try takes them over.
    _engine
      ..errorListener = attempt.error
      ..statusListener = attempt.status;
    try {
      await _engine.listen(
        onResult: attempt.result,
        onSoundLevelChange: attempt.level,
        listenOptions: SpeechListenOptions(
          localeId: locale,
          listenFor: listenFor,
          pauseFor: pauseFor,
          cancelOnError: true,
          listenMode: ListenMode.confirmation,
        ),
      );
    } on Exception {
      attempt.end(const HeardNothing());
    }
    final hearing = await attempt.hearing.timeout(
      giveUp,
      onTimeout: () {
        unawaited(_engine.cancel().onError<Object>((_, _) {}));
        return const HeardNothing();
      },
    );
    if (identical(_try, attempt)) _try = null;
    return hearing;
  }

  /// Null once the recognizer is ready, after Android's microphone prompt when it is needed; otherwise why not.
  Future<Hearing?> _ready() async {
    try {
      if (await _engine.initialize(options: [SpeechToText.androidNoBluetooth])) return null;
    } on Exception {
      // The plugin throws when the phone has no recognizer at all.
      return const SpeechUnavailable();
    }
    return await allowed() ? const SpeechUnavailable() : const SpeechDenied();
  }

  @override
  Future<void> stop() async {
    if (_try != null) await _engine.stop();
  }

  @override
  Future<void> cancel() async {
    final attempt = _try;
    if (attempt == null) return;
    attempt.end(const HeardNothing());
    await _engine.cancel();
  }

  @override
  Future<void> turnOff() => _settings.setSpeaking(false);
}

/// One try's events from the plugin, turned into one [Hearing]: the final result, an error, or done without either.
class SpeechTry {
  SpeechTry({this.onLevel});

  /// How long after done a result or error may still arrive.
  static const grace = Duration(milliseconds: 400);

  final void Function(double level)? onLevel;
  final _done = Completer<Hearing>();
  Timer? _quiet;

  Future<Hearing> get hearing => _done.future;

  void result(SpeechRecognitionResult result) {
    if (!result.finalResult) return;
    final guesses = [
      for (final words in result.alternates)
        if (words.recognizedWords.trim().isNotEmpty) words.recognizedWords,
    ];
    end(guesses.isEmpty ? const HeardNothing() : Heard(guesses));
  }

  void error(SpeechRecognitionError error) => end(hearingOf(error.errorMsg));

  void status(String status) {
    if (status == SpeechToText.doneStatus) _quiet ??= Timer(grace, () => end(const HeardNothing()));
  }

  void level(double rmsDb) => onLevel?.call(loudness(rmsDb));

  void end(Hearing hearing) {
    _quiet?.cancel();
    if (!_done.isCompleted) _done.complete(hearing);
  }
}

/// What an error from the plugin means for the try: the names are the plugin's for Android's SpeechRecognizer codes.
Hearing hearingOf(String error) => switch (error) {
  'error_network' ||
  'error_network_timeout' ||
  'error_server' ||
  'error_server_disconnected' ||
  'error_too_many_requests' => const SpeechOffline(),
  'error_permission' => const SpeechDenied(),
  'error_language_not_supported' || 'error_language_unavailable' => const SpeechUnavailable(),
  // No speech, no match, a busy or confused recognizer, a microphone hiccup: worth another try.
  _ => const HeardNothing(),
};

/// Android's loudness in dB (about -2 in silence to 10 when speaking up) as 0 to 1.
double loudness(double rmsDb) => ((rmsDb + 2) / 12).clamp(0.0, 1.0);

/// Whether the phone can reach the internet now: a DNS lookup of Google's host, given two seconds.
Future<bool> lookupOnline() async {
  try {
    final found = await InternetAddress.lookup('www.google.com').timeout(const Duration(seconds: 2));
    return found.isNotEmpty;
  } on SocketException {
    return false;
  } on TimeoutException {
    return false;
  }
}
