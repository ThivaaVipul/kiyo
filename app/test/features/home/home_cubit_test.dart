import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/core/content/content.dart';
import 'package:kiyo/features/home/cubit/home_cubit.dart';

import '../../app/app_harness.dart';
import '../../support/core_fakes.dart';
import '../../support/fakes.dart';
import '../../support/letters_fixture.dart';

class _BrokenProgress extends FakeProgressStore {
  bool broken = true;

  @override
  Future<Set<String>> completedLessons() async => broken ? throw Exception('no database') : super.completedLessons();
}

/// A course whose letter sets are listed but can't be read.
class _UnreadableSets implements ContentRepository {
  _UnreadableSets(this._content);

  final ContentRepository _content;

  @override
  Future<Course> course() => _content.course();

  @override
  Future<Lesson> lesson(String id) => _content.lesson(id);

  @override
  Future<LetterSet> letterSet(String id) async => throw Exception('no set $id');

  @override
  Future<List<Sign>> signs() => _content.signs();

  @override
  Future<Phrase> phrase(String id) => _content.phrase(id);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final content = AssetContentRepository();
  final now = DateTime(2026, 12, 2, 9);

  HomeCubit cubit(FakeProgressStore progress, {FakeSettingsStore? settings}) =>
      HomeCubit(content: content, progress: progress, settings: settings ?? FakeSettingsStore(), now: () => now);

  Future<HomeReady> ready(HomeCubit home) async {
    await home.refresh();
    return home.state as HomeReady;
  }

  List<LessonStatus> statuses(HomeReady state) => [for (var i = 0; i < state.stops.length; i++) state.statusOf(i)];

  test('a new learner has lesson 1 open and the rest locked', () async {
    final state = await ready(cubit(FakeProgressStore()));
    expect(state.lessons.map((l) => l.id), [for (final entry in (await content.course()).lessons) entry.id]);
    expect(state.stops.map((stop) => stop.id), [for (final item in (await content.course()).path) item.id]);
    expect(statuses(state), [LessonStatus.open, for (var i = 1; i < state.stops.length; i++) LessonStatus.locked]);
    expect(state.next, 0);
    expect((state.due, state.streak, state.today, state.goal), (0, 0, 0, 1));
  });

  test('finishing a lesson opens the stop after it', () async {
    final progress = FakeProgressStore();
    await finishLesson(progress, 'hello', at: now);
    final state = await ready(cubit(progress));
    expect(statuses(state), [
      LessonStatus.done,
      LessonStatus.open,
      for (var i = 2; i < state.stops.length; i++) LessonStatus.locked,
    ]);
    expect(state.next, 1);
  });

  test('once every lesson and letter set is done there is nothing next', () async {
    final path = (await content.course()).path;
    final progress = FakeProgressStore()..done.addAll([for (final item in path) item.id]);
    final state = await ready(cubit(progress));
    expect(state.next, isNull);
    expect(statuses(state), everyElement(LessonStatus.done));
  });

  test('counts the due phrases, the streak, today and the goal', () async {
    final progress = FakeProgressStore();
    await finishLesson(progress, 'hello', at: now.subtract(const Duration(days: 2)), phrases: 9);
    await progress.recordSession(now.subtract(const Duration(days: 1)));
    await progress.recordSession(now);
    final state = await ready(cubit(progress, settings: FakeSettingsStore(dailyGoal: 2)));
    expect(state.due, 9);
    expect(state.streak, 3);
    expect(state.today, 1);
    expect(state.goal, 2);
  });

  test('groups the path by unit, in course order, each letter set with the lesson before it', () async {
    final state = await ready(cubit(FakeProgressStore()));
    final course = await content.course();
    final unitOf = {for (final lesson in course.lessons) lesson.id: lesson.unit};
    final expected = <List<int>>[];
    String? unit;
    for (final (i, item) in course.path.indexed) {
      // A letter set keeps the unit of the lesson before it.
      final here = unitOf[item.id] ?? unit;
      if (here != unit) expected.add([]);
      unit = here;
      expected.last.add(i);
    }
    expect(state.units, expected);
    expect(state.units.length, greaterThanOrEqualTo(2), reason: 'First words, then Getting around');
  });

  test('reloads after every progress change', () async {
    final progress = FakeProgressStore();
    final home = cubit(progress);
    addTearDown(home.close);
    await ready(home);
    final next = expectLater(home.stream, emits(isA<HomeReady>().having((s) => s.next, 'next', 1)));
    await finishLesson(progress, 'hello', at: now);
    await next;
  });

  test('says so when progress cannot be read, and keeps what it showed on a later failure', () async {
    final progress = _BrokenProgress();
    final home = cubit(progress);
    await home.refresh();
    expect(home.state, isA<HomeFailed>());

    progress.broken = false;
    await home.refresh();
    expect(home.state, isA<HomeReady>());
    progress.broken = true;
    await home.refresh();
    expect(home.state, isA<HomeReady>());
  });

  group('with letter sets', () {
    late AssetContentRepository letters;
    final path = [for (final item in LettersFixture.path) item.id];

    setUpAll(() async => letters = await lettersContent());

    HomeCubit withSets(FakeProgressStore progress, {ContentRepository? content}) =>
        HomeCubit(content: content ?? letters, progress: progress, settings: FakeSettingsStore(), now: () => now);

    test('walks the path of lessons and sets, each open once the one before is done', () async {
      final progress = FakeProgressStore();
      var state = await ready(withSets(progress));
      expect(state.stops.map((stop) => stop.id), path);
      expect(statuses(state), [LessonStatus.open, for (var i = 1; i < path.length; i++) LessonStatus.locked]);

      await finishLesson(progress, 'hello', at: now);
      state = await ready(withSets(progress));
      expect(statuses(state).take(3), [LessonStatus.done, LessonStatus.open, LessonStatus.locked]);
      expect(state.next, 1);

      progress.done.add(LettersFixture.first);
      state = await ready(withSets(progress));
      expect(statuses(state).take(4), [LessonStatus.done, LessonStatus.done, LessonStatus.open, LessonStatus.locked]);
      expect(state.next, 2);
    });

    test("a set's stop carries its first letter, its number among the sets and its letters", () async {
      final state = await ready(withSets(FakeProgressStore()));
      final [hello, first, aboutMe, second, ...] = state.stops;
      expect((first.kind, first.letter, first.number, first.count), (PathKind.letters, 'a', 1, 6));
      expect(first.title.en, 'First letters');
      expect((second.letter, second.number, second.count), ('g', 2, 4));
      expect((hello.kind, hello.letter, hello.number, hello.count), (PathKind.lesson, null, 1, 9));
      expect(aboutMe.number, 2);
    });

    test('a set joins the unit of the lesson before it', () async {
      final state = await ready(withSets(FakeProgressStore()));
      expect(state.units, [
        [for (var i = 0; i < path.length; i++) i],
      ]);
      expect(state.stops.map((stop) => stop.unit).toSet(), {'first-words'});
    });

    test("a set that can't be read keeps its place, with no letter", () async {
      final state = await ready(withSets(FakeProgressStore(), content: _UnreadableSets(letters)));
      expect(state.stops.map((stop) => stop.id), path);
      expect(state.stops.map((stop) => stop.letter), everyElement(isNull));
    });
  });
}
