import 'package:equatable/equatable.dart';

/// How a practice answer went, as FSRS reads it: right first try is good, right after a miss is hard,
/// a miss is again. Easy is unused for now.
enum Rating { again, hard, good, easy }

class DayStats extends Equatable {
  const DayStats({required this.sessions, required this.reviews});

  /// Lesson and review sessions finished that day.
  final int sessions;

  /// Phrases reviewed that day.
  final int reviews;

  @override
  List<Object?> get props => [sessions, reviews];
}

/// The learner's progress, kept on the phone (drift). Days are local calendar days.
abstract interface class ProgressStore {
  Future<Set<String>> completedLessons();

  /// Marks a lesson done and gives each phrase it taught a review card, rated at [at] by how the lesson's
  /// practice went ([ratings]; good for a phrase not in it), so its first review comes when FSRS says:
  /// sooner for a phrase still missed. A phrase that has a card already keeps its schedule.
  Future<void> completeLesson(
    String lessonId,
    List<String> phraseIds,
    DateTime at, {
    Map<String, Rating> ratings = const {},
  });

  /// Records one practice answer for a phrase and reschedules its card.
  Future<void> review(String phraseId, Rating rating, DateTime at);

  /// Phrases whose review is due at [now], most overdue first, at most [limit].
  Future<List<String>> duePhrases(DateTime now, {int limit = 20});

  /// A finished lesson or review session; feeds the daily goal and the streak.
  Future<void> recordSession(DateTime at);

  /// Days in a row with at least one session, ending today, or yesterday when today has none yet.
  Future<int> streak(DateTime today);

  Future<DayStats> day(DateTime day);

  /// Fires after every change, so Home can refresh.
  Stream<void> get changes;
}
