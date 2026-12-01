import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/core/feedback/feedback.dart';

import '../../support/fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  /// The haptic kinds asked of the phone, in order.
  late List<String?> buzzes;
  late List<FakeSound> sounds;

  setUp(() {
    buzzes = [];
    sounds = [];
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') buzzes.add(call.arguments as String?);
      return null;
    });
  });
  tearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));

  FeedbackPlayer playerFor(FakeSettingsStore store, {Cue? failing}) => FeedbackPlayer(
    settings: store,
    newSound: () {
      // Sounds are made in Cue order, so the failing one is the cue's own.
      final sound = FakeSound(fails: failing != null && sounds.length == failing.index);
      sounds.add(sound);
      return sound;
    },
  );

  FakeSound soundOf(Cue cue) => sounds.singleWhere((sound) => sound.asset == cue.asset);

  test('preloads every sound once', () async {
    final player = playerFor(FakeSettingsStore());
    await player.preload();
    await player.preload();
    expect(sounds.map((sound) => sound.asset), [for (final cue in Cue.values) cue.asset]);
  });

  test('plays a cue with its buzz', () async {
    final player = playerFor(FakeSettingsStore());
    await player.play(Cue.right);
    expect(soundOf(Cue.right).plays, 1);
    expect(soundOf(Cue.wrong).plays, 0);
    expect(buzzes, ['HapticFeedbackType.lightImpact']);
  });

  test('taps twice for a wrong answer, in step with its two notes', () async {
    final player = playerFor(FakeSettingsStore());
    final watch = Stopwatch()..start();
    await player.play(Cue.wrong);
    expect(buzzes, ['HapticFeedbackType.lightImpact', 'HapticFeedbackType.lightImpact']);
    expect(watch.elapsed, greaterThanOrEqualTo(FeedbackPlayer.buzzGap));
  });

  test('stays silent with the sound off', () async {
    final player = playerFor(FakeSettingsStore(sound: false));
    await player.play(Cue.done);
    expect(sounds.every((sound) => sound.plays == 0), isTrue);
    expect(buzzes, ['HapticFeedbackType.mediumImpact']);
  });

  test('stays still with vibration off', () async {
    final player = playerFor(FakeSettingsStore(vibration: false));
    await player.play(Cue.tap);
    expect(soundOf(Cue.tap).plays, 1);
    expect(buzzes, isEmpty);
  });

  test('follows a switch flipped after it started', () async {
    final store = FakeSettingsStore();
    final player = playerFor(store);
    await player.play(Cue.right);
    await store.setSound(false);
    await store.setVibration(false);
    await player.play(Cue.right);
    expect(soundOf(Cue.right).plays, 1);
    expect(buzzes, hasLength(1));
  });

  test('a sound that fails to load stays silent and the rest still play', () async {
    final player = playerFor(FakeSettingsStore(), failing: Cue.right);
    await player.play(Cue.right);
    await player.play(Cue.done);
    expect(sounds[Cue.right.index].disposed, isTrue);
    expect(soundOf(Cue.done).plays, 1);
    expect(buzzes, ['HapticFeedbackType.lightImpact', 'HapticFeedbackType.mediumImpact']);
  });

  test('releases every sound', () async {
    final player = playerFor(FakeSettingsStore());
    await player.preload();
    await player.dispose();
    expect(sounds.every((sound) => sound.disposed), isTrue);
  });

  test('every cue has its sound bundled', () async {
    for (final cue in Cue.values) {
      final data = await rootBundle.load(cue.asset);
      expect(data.lengthInBytes, greaterThan(1000), reason: cue.asset);
    }
  });
}
