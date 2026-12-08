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

  /// The longest a try listens; Google ends it sooner, once the learner stops speaking. No pause is set: the
  /// plugin's pause counts from the last recognized words, and Sinhala often has none until the end, so it cut
  /// learners off three seconds after the tap.
  static const listenFor = Duration(seconds: 10);

  /// A try that the plugin never ends (no result, error or status) gives up after this.
  static const giveUp = Duration(seconds: 16);

  /// How long a cancelled try takes to let go of the recognizer: Android 10 drops it 50 ms after a cancel.
  static const settle = Duration(milliseconds: 150);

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
    // After its answer the plugin counts the last try as listening for a while more, and won't start another
    // until then: a quick second tap heard nothing.
    if (_engine.isListening) {
      try {
        await _engine.cancel();
      } on Exception {
        // It stopped meanwhile.
      }
      await Future<void>.delayed(settle);
    }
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
        return attempt.heardSoFar;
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
/// Words recognized on the way count too, so a try that ends without its final result still judges them.
class SpeechTry {
  SpeechTry({this.onLevel});

  /// How long after listening is done the final result may still arrive: Google sends it over the network.
  static const answerWait = Duration(seconds: 3);

  final void Function(double level)? onLevel;
  final _done = Completer<Hearing>();
  Timer? _waiting;
  var _listening = false;
  var _partial = const <String>[];

  Future<Hearing> get hearing => _done.future;

  /// What was heard before the final result: the last words recognized on the way, or nothing.
  Hearing get heardSoFar => _partial.isEmpty ? const HeardNothing() : Heard(_partial);

  void result(SpeechRecognitionResult result) {
    final guesses = [
      for (final words in result.alternates)
        if (words.recognizedWords.trim().isNotEmpty) words.recognizedWords,
    ];
    if (!result.finalResult) {
      if (guesses.isNotEmpty) _partial = guesses;
      return;
    }
    // The words on the way stay as guesses: a final result can drop some of them.
    final all = {...guesses, ..._partial}.toList();
    end(all.isEmpty ? const HeardNothing() : Heard(all));
  }

  /// An error ends the try, but words already recognized are still judged.
  void error(SpeechRecognitionError error) {
    final hearing = hearingOf(error.errorMsg);
    end(_partial.isEmpty ? hearing : heardSoFar);
  }

  void status(String status) {
    // A done before this try's own listening belongs to the last try.
    if (status == SpeechToText.listeningStatus) _listening = true;
    if (status == SpeechToText.doneStatus && _listening) _waiting ??= Timer(answerWait, () => end(heardSoFar));
  }

  void level(double rmsDb) => onLevel?.call(loudness(rmsDb));

  void end(Hearing hearing) {
    _waiting?.cancel();
    if (!_done.isCompleted) _done.complete(hearing);
  }
}

/// What an error from the plugin means for the try: the names are the plugin's for Android's SpeechRecognizer codes.
/// The recognizer's own permission error is its app's microphone, not Kiyo's, so it reads as unavailable.
Hearing hearingOf(String error) => switch (error) {
  'error_network' ||
  'error_network_timeout' ||
  'error_server' ||
  'error_server_disconnected' ||
  'error_too_many_requests' => const SpeechOffline(),
  'error_permission' || 'error_language_not_supported' || 'error_language_unavailable' => const SpeechUnavailable(),
  // No speech, no match, a busy or confused recognizer, a microphone hiccup: worth another try.
  _ => const HeardNothing(),
};

/// Android's loudness in dB (about -2 in silence to 10 when speaking up) as 0 to 1.
double loudness(double rmsDb) => ((rmsDb + 2) / 12).clamp(0.0, 1.0);

/// Whether the phone seems online: a DNS lookup of Google's host that fails says no. One slower than [wait] counts
/// as online, since mobile data often answers late and a try reports a lost connection itself.
Future<bool> lookupOnline({
  Future<List<InternetAddress>> Function(String host) lookup = InternetAddress.lookup,
  Duration wait = const Duration(seconds: 2),
}) async {
  try {
    final found = await lookup('www.google.com').timeout(wait);
    return found.isNotEmpty;
  } on SocketException {
    return false;
  } on TimeoutException {
    return true;
  }
}
