import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/core/progress/drift_progress_store.dart';
import 'package:kiyo/core/progress/progress_store.dart';

void main() {
  late DriftProgressStore store;

  setUp(() => store = DriftProgressStore.memory());
  tearDown(() => store.close());

  // Whole seconds, as the database keeps them.
  final start = DateTime(2026, 3, 2, 9);
  DateTime later(Duration by) => start.add(by);

  group('cards', () {
    test('finishing a lesson gives its phrases cards due days later', () async {
      await store.completeLesson('hello', ['hello.a', 'hello.b'], start);

      expect(await store.completedLessons(), {'hello'});
      // Good on a new card waits two to five days (FSRS fuzzes it).
      expect(await store.duePhrases(later(const Duration(days: 1))), isEmpty);
      expect(await store.duePhrases(later(const Duration(days: 6))), unorderedEquals(['hello.a', 'hello.b']));
    });

    test('finishing a lesson again keeps its cards where they were', () async {
      await store.completeLesson('hello', ['hello.a'], start);
      final month = later(const Duration(days: 30));
      await store.completeLesson('hello', ['hello.a'], month);

      expect(await store.duePhrases(month), ['hello.a']);
    });

    test('a phrase missed in the lesson gets a card due sooner than one it got right', () async {
      await store.completeLesson(
        'm',
        ['m.missed', 'm.shaky', 'm.right', 'm.unrated'],
        start,
        ratings: {'m.missed': Rating.again, 'm.shaky': Rating.hard, 'm.right': Rating.good},
      );

      // Again and hard on a new card wait a day; good, and a phrase given no rating, two to five.
      expect(await store.duePhrases(later(const Duration(hours: 23))), isEmpty);
      expect(await store.duePhrases(later(const Duration(days: 1))), ['m.missed', 'm.shaky']);
      final week = await store.duePhrases(later(const Duration(days: 6)));
      expect(week.take(2), ['m.missed', 'm.shaky']);
      expect(week.skip(2), unorderedEquals(['m.right', 'm.unrated']));
    });

    test('finishing a lesson again keeps a card where it was, whatever the new rating', () async {
      await store.completeLesson('hello', ['hello.a'], start);
      final month = later(const Duration(days: 30));
      await store.completeLesson('hello', ['hello.a'], month, ratings: {'hello.a': Rating.again});

      expect(await store.duePhrases(later(const Duration(days: 6))), ['hello.a']);
    });

    test('answers reschedule: again soon, hard later, good latest', () async {
      await store.completeLesson('l', ['l.again', 'l.hard', 'l.good'], start);
      final t = later(const Duration(days: 10));
      await store.review('l.again', Rating.again, t);
      await store.review('l.hard', Rating.hard, t);
      await store.review('l.good', Rating.good, t);

      expect(await store.duePhrases(t.add(const Duration(minutes: 9))), isEmpty);
      expect(await store.duePhrases(t.add(const Duration(minutes: 10))), ['l.again']);
      // Hard waits five to ten days and good about three weeks.
      expect(await store.duePhrases(t.add(const Duration(days: 4))), ['l.again']);
      expect(await store.duePhrases(t.add(const Duration(days: 11))), ['l.again', 'l.hard']);
      expect(await store.duePhrases(t.add(const Duration(days: 30))), ['l.again', 'l.hard', 'l.good']);
    });

    test('an answer before the lesson is finished is only logged', () async {
      await store.review('l.a', Rating.again, start);

      expect(await store.duePhrases(later(const Duration(days: 365))), isEmpty);
      expect(await store.day(start), const DayStats(sessions: 0, reviews: 1));
    });

    test('lists the most overdue first, teaching order on a tie, up to the limit', () async {
      await store.completeLesson('d', ['d.a', 'd.b', 'd.c', 'd.d'], start);
      final t = later(const Duration(days: 20));
      await store.review('d.d', Rating.again, t);
      await store.review('d.c', Rating.again, t.add(const Duration(minutes: 1)));
      await store.review('d.a', Rating.again, t.add(const Duration(minutes: 1)));
      final now = t.add(const Duration(days: 1));

      expect(await store.duePhrases(now), ['d.b', 'd.d', 'd.a', 'd.c']);
      expect(await store.duePhrases(now, limit: 2), ['d.b', 'd.d']);
      expect(await store.duePhrases(now, limit: 0), isEmpty);
    });
  });

  group('days', () {
    final today = DateTime(2026, 3, 10, 20);
    DateTime daysAgo(int days) => DateTime(today.year, today.month, today.day - days, 8);

    test('the streak counts days in a row up to yesterday until today has a session', () async {
      expect(await store.streak(today), 0);

      for (final ago in [3, 3, 2, 1]) {
        await store.recordSession(daysAgo(ago));
      }
      expect(await store.streak(today), 3);

      await store.recordSession(daysAgo(0));
      expect(await store.streak(today), 4);
    });

    test('a missed day ends the streak', () async {
      for (final ago in [5, 4, 2, 1]) {
        await store.recordSession(daysAgo(ago));
      }
      expect(await store.streak(today), 2);
      expect(await store.streak(DateTime(2026, 3, 12, 9)), 0);
    });

    test('days are local calendar days', () async {
      await store.recordSession(DateTime(2026, 3, 1, 23, 59));
      await store.recordSession(DateTime(2026, 3, 2, 0, 1));

      expect(await store.streak(DateTime(2026, 3, 2, 12)), 2);
      expect((await store.day(DateTime(2026, 3, 1))).sessions, 1);
      expect((await store.day(DateTime(2026, 3, 2, 18))).sessions, 1);
    });

    test("a day's stats count its sessions and the phrases reviewed", () async {
      await store.completeLesson('s', ['s.a', 's.b', 's.c'], start);
      await store.recordSession(start);
      await store.recordSession(later(const Duration(hours: 1)));
      await store.recordSession(later(const Duration(days: 1)));
      await store.review('s.a', Rating.again, later(const Duration(hours: 2)));
      await store.review('s.a', Rating.hard, later(const Duration(hours: 3)));
      await store.review('s.b', Rating.good, later(const Duration(hours: 4)));
      await store.review('s.c', Rating.good, later(const Duration(days: 1)));

      expect(await store.day(start), const DayStats(sessions: 2, reviews: 2));
      expect(await store.day(later(const Duration(days: 1))), const DayStats(sessions: 1, reviews: 1));
      expect(await store.day(later(const Duration(days: -1))), const DayStats(sessions: 0, reviews: 0));
    });
  });

  test('changes fires after every change', () async {
    final fired = store.changes.take(3).toList();

    await store.completeLesson('c', ['c.a'], start);
    await store.review('c.a', Rating.good, later(const Duration(days: 3)));
    await store.recordSession(start);

    expect(await fired, hasLength(3));
  });
}
