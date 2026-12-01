/// The one daily reminder, a local notification (inexact, so no exact-alarm permission).
abstract interface class Reminder {
  /// Schedules it every day at [minutes] after midnight, asking for the notification permission when
  /// needed. False when the learner says no.
  Future<bool> schedule(int minutes, {required String title, required String body});

  Future<void> cancel();
}
