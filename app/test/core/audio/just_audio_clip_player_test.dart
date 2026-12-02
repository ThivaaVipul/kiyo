import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';

import 'package:kiyo/core/audio/just_audio_clip_player.dart';
import 'package:kiyo/core/content/content.dart';

/// Logs the calls; a load can be held back or made to fail.
class FakeEngine implements ClipEngine {
  final calls = <String>[];
  final _state = StreamController<PlayerState>.broadcast();
  final _position = StreamController<Duration>.broadcast();
  Completer<void>? holdLoad;
  bool failLoads = false;
  bool disposed = false;

  void emit(bool playing, ProcessingState processing) => _state.add(PlayerState(playing, processing));

  @override
  Future<void> setAsset(String asset) async {
    calls.add('load $asset');
    if (failLoads) throw PlayerException(0, 'missing', 0);
    await holdLoad?.future;
  }

  @override
  Future<void> seek(Duration position) async => calls.add('seek ${position.inMilliseconds}');

  @override
  Future<void> setSpeed(double speed) async => calls.add('speed $speed');

  @override
  Future<void> play() async => calls.add('play');

  @override
  Future<void> pause() async => calls.add('pause');

  @override
  Stream<Duration> get position => _position.stream;

  @override
  Stream<PlayerState> get state => _state.stream;

  @override
  Future<void> dispose() async {
    disposed = true;
    await _state.close();
    await _position.close();
  }
}

void main() {
  const hello = Clip(file: 'audio/f2/hello.a.ogg', ms: 900, mouth: '0120');
  const thanks = Clip(file: 'audio/m2/thanks.a.ogg', ms: 700, mouth: '010');

  late FakeEngine engine;
  late JustAudioClipPlayer player;

  setUp(() {
    engine = FakeEngine();
    player = JustAudioClipPlayer(engine: engine);
  });
  tearDown(() => player.dispose());

  test('plays a clip from its asset at the asked speed', () async {
    await player.play(hello, speed: 0.75);
    expect(engine.calls, ['pause', 'load assets/audio/f2/hello.a.ogg', 'speed 0.75', 'play']);
  });

  test('replays the loaded clip from the start without loading it again', () async {
    await player.play(hello);
    engine.calls.clear();
    await player.play(hello, speed: 0.75);
    expect(engine.calls, ['pause', 'seek 0', 'speed 0.75', 'play']);
  });

  test('a new clip stops the last before it loads', () async {
    await player.play(hello);
    engine.calls.clear();
    await player.play(thanks);
    expect(engine.calls, ['pause', 'load assets/audio/m2/thanks.a.ogg', 'speed 1.0', 'play']);
  });

  test('a play overtaken while its clip loads stays silent', () async {
    engine.holdLoad = Completer<void>();
    final first = player.play(hello);
    await Future<void>.delayed(Duration.zero);
    final held = engine.holdLoad!;
    engine.holdLoad = null;
    await player.play(thanks);
    held.complete();
    await first;

    expect(engine.calls.where((call) => call == 'play'), hasLength(1));
    expect(engine.calls.last, 'play');
    // The overtaken clip was never marked loaded, so playing it again loads it.
    engine.calls.clear();
    await player.play(hello);
    expect(engine.calls, contains('load assets/audio/f2/hello.a.ogg'));
  });

  test('stop pauses and keeps a loading clip silent', () async {
    engine.holdLoad = Completer<void>();
    final pending = player.play(hello);
    await Future<void>.delayed(Duration.zero);
    await player.stop();
    engine.holdLoad!.complete();
    await pending;

    expect(engine.calls, ['pause', 'load assets/audio/f2/hello.a.ogg', 'pause']);
  });

  test('a clip that fails to load stays silent and loads again next time', () async {
    engine.failLoads = true;
    await player.play(hello);
    engine.failLoads = false;
    await player.play(hello);

    expect(engine.calls.where((call) => call.startsWith('load')), hasLength(2));
    expect(engine.calls.where((call) => call == 'play'), hasLength(1));
  });

  test('playing ends with the clip, though just_audio stays playing', () async {
    final seen = <bool>[];
    final subscription = player.playing.listen(seen.add);
    engine
      ..emit(false, ProcessingState.ready)
      ..emit(true, ProcessingState.loading)
      ..emit(true, ProcessingState.ready)
      ..emit(true, ProcessingState.completed)
      ..emit(false, ProcessingState.completed);
    await Future<void>.delayed(Duration.zero);
    await subscription.cancel();

    expect(seen, [false, true, false]);
  });

  test('dispose releases the player', () async {
    await player.dispose();
    expect(engine.disposed, isTrue);
  });
}
