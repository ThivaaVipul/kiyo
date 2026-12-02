import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/core/content/content.dart';
import 'package:kiyo/features/home/cubit/home_cubit.dart';

import '../../app/app_harness.dart';
import '../../support/core_fakes.dart';
import '../../support/fakes.dart';

class _BrokenProgress extends FakeProgressStore {
  bool broken = true;

  @override
  Future<Set<String>> completedLessons() async => broken ? throw Exception('no database') : super.completedLessons();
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

  test('a new learner has lesson 1 open and the rest locked', () async {
    final state = await ready(cubit(FakeProgressStore()));
    expect(state.lessons.map((l) => l.id), ['hello', 'about-me', 'numbers', 'money']);
    expect(
      [for (var i = 0; i < 4; i++) state.statusOf(i)],
      [LessonStatus.open, LessonStatus.locked, LessonStatus.locked, LessonStatus.locked],
    );
    expect(state.next, 0);
    expect((state.due, state.streak, state.today, state.goal), (0, 0, 0, 1));
  });

  test('finishing a lesson opens the next one', () async {
    final progress = FakeProgressStore();
    await finishLesson(progress, 'hello', at: now);
    final state = await ready(cubit(progress));
    expect(
      [for (var i = 0; i < 4; i++) state.statusOf(i)],
      [LessonStatus.done, LessonStatus.open, LessonStatus.locked, LessonStatus.locked],
    );
    expect(state.next, 1);
  });

  test('once every lesson is done there is no next lesson', () async {
    final progress = FakeProgressStore()..done.addAll(['hello', 'about-me', 'numbers', 'money']);
    final state = await ready(cubit(progress));
    expect(state.next, isNull);
    expect([for (var i = 0; i < 4; i++) state.statusOf(i)], everyElement(LessonStatus.done));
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

  test('groups the lessons by unit, in course order', () async {
    final state = await ready(cubit(FakeProgressStore()));
    expect(state.units, [
      [0, 1, 2, 3],
    ]);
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
}
