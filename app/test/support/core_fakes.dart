import 'dart:async';

import 'package:kiyo/core/audio/clip_player.dart';
import 'package:kiyo/core/content/content.dart';
import 'package:kiyo/core/progress/progress_store.dart';
import 'package:kiyo/core/reminder/reminder.dart';
import 'package:kiyo/core/speech/speech_check.dart';

DateTime _day(DateTime t) => DateTime(t.year, t.month, t.day);

/// In-memory progress with a simple schedule: good waits a day, hard half a day, again ten minutes.
class FakeProgressStore implements ProgressStore {
  final done = <String>{};
  final due = <String, DateTime>{};
  final answers = <(String, Rating)>[];
  final sessions = <DateTime>[];
  final _changes = StreamController<void>.broadcast();

  /// How long each rating waits before the phrase is due again.
  static const waits = {
    Rating.again: Duration(minutes: 10),
    Rating.hard: Duration(hours: 12),
    Rating.good: Duration(days: 1),
    Rating.easy: Duration(days: 3),
  };

  @override
  Future<Set<String>> completedLessons() async => {...done};

  @override
  Future<void> completeLesson(
    String lessonId,
    List<String> phraseIds,
    DateTime at, {
    Map<String, Rating> ratings = const {},
  }) async {
    done.add(lessonId);
    for (final id in phraseIds) {
      due.putIfAbsent(id, () => at.add(waits[ratings[id] ?? Rating.good]!));
    }
    _changes.add(null);
  }

  /// Like the real store, an answer for a phrase with no card yet (its lesson not finished) is only logged.
  @override
  Future<void> review(String phraseId, Rating rating, DateTime at) async {
    answers.add((phraseId, rating));
    if (due.containsKey(phraseId)) due[phraseId] = at.add(waits[rating]!);
    _changes.add(null);
  }

  @override
  Future<List<String>> duePhrases(DateTime now, {int limit = 20}) async {
    final ready = due.entries.where((e) => !e.value.isAfter(now)).toList()..sort((a, b) => a.value.compareTo(b.value));
    return [for (final e in ready.take(limit)) e.key];
  }

  @override
  Future<void> recordSession(DateTime at) async {
    sessions.add(at);
    _changes.add(null);
  }

  @override
  Future<int> streak(DateTime today) async {
    final days = {for (final s in sessions) _day(s)};
    var day = _day(today);
    if (!days.contains(day)) day = day.subtract(const Duration(days: 1));
    var count = 0;
    while (days.contains(day)) {
      count++;
      day = day.subtract(const Duration(days: 1));
    }
    return count;
  }

  @override
  Future<DayStats> day(DateTime day) async {
    final d = _day(day);
    return DayStats(sessions: sessions.where((s) => _day(s) == d).length, reviews: answers.length);
  }

  @override
  Stream<void> get changes => _changes.stream;
}

/// Records what was played; tests push positions to drive the mouth.
class FakeClipPlayer implements ClipPlayer {
  final played = <(Clip, double)>[];
  final _position = StreamController<Duration>.broadcast();
  final _playing = StreamController<bool>.broadcast();

  void emit(Duration position) => _position.add(position);

  @override
  Future<void> play(Clip clip, {double speed = 1}) async {
    played.add((clip, speed));
    _playing.add(true);
  }

  @override
  Future<void> stop() async => _playing.add(false);

  @override
  Stream<Duration> get position => _position.stream;

  @override
  Stream<bool> get playing => _playing.stream;

  @override
  Future<void> dispose() async {
    await _position.close();
    await _playing.close();
  }
}

/// Speak and check with scripted hearings: [offer] and [allow] answer the checks, and each listen gives the next of
/// [hearings] (heard nothing once they run out), at once, or with [hold] when the test says: [finish], stop or cancel.
class FakeSpeechCheck implements SpeechCheck {
  FakeSpeechCheck({this.offer = true, this.allow = true, List<Hearing> hearings = const [], this.hold = false})
    : hearings = [...hearings];

  bool offer;
  bool allow;
  final List<Hearing> hearings;
  bool hold;
  bool turnedOff = false;
  int listens = 0;
  int stops = 0;
  int cancels = 0;

  /// The loudness each listen reports while it runs.
  static const level = 0.6;

  Completer<Hearing>? _held;
  Hearing _next = const HeardNothing();

  @override
  Future<bool> offered() async => offer && !turnedOff;

  @override
  Future<bool> allowed() async => allow;

  @override
  Future<Hearing> listen({void Function(double level)? onLevel}) async {
    listens++;
    onLevel?.call(level);
    _next = hearings.isEmpty ? const HeardNothing() : hearings.removeAt(0);
    if (!hold) return _next;
    final held = _held = Completer<Hearing>();
    return held.future;
  }

  /// Ends a held listen with its scripted hearing.
  void finish() => _end(_next);

  void _end(Hearing hearing) {
    final held = _held;
    _held = null;
    if (held != null && !held.isCompleted) held.complete(hearing);
  }

  @override
  Future<void> stop() async {
    stops++;
    finish();
  }

  @override
  Future<void> cancel() async {
    cancels++;
    _end(const HeardNothing());
  }

  @override
  Future<void> turnOff() async => turnedOff = true;
}

class FakeReminder implements Reminder {
  FakeReminder({this.allowed = true});

  bool allowed;
  int? minutes;

  @override
  Future<bool> schedule(int minutes, {required String title, required String body}) async {
    if (allowed) this.minutes = minutes;
    return allowed;
  }

  @override
  Future<void> cancel() async => minutes = null;
}
