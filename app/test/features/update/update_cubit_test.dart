import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/features/update/cubit/update_cubit.dart';

import '../../support/fakes.dart';

void main() {
  final now = DateTime(2026, 12, 1, 8);
  late FakeSettingsStore store;
  late FakeUpdateSource source;

  setUp(() {
    store = FakeSettingsStore();
    source = FakeUpdateSource();
  });

  UpdateCubit cubit({bool enabled = true, int installed = 1000}) =>
      UpdateCubit(source: source, store: store, installed: installed, enabled: enabled, now: () => now);

  blocTest<UpdateCubit, UpdateState>(
    'a build that does not update never asks',
    build: () => cubit(enabled: false),
    act: (c) async {
      await c.checkDaily();
      await c.checkNow();
    },
    expect: () => <UpdateState>[],
    verify: (_) => expect(source.calls, 0),
  );

  blocTest<UpdateCubit, UpdateState>(
    'shows a newer release',
    setUp: () => source.release = releaseOf('0.2.0'),
    build: cubit,
    act: (c) => c.checkDaily(),
    expect: () => [const UpdateChecking(), UpdateReady(releaseOf('0.2.0'))],
    verify: (_) => expect(store.lastUpdateCheck, now),
  );

  blocTest<UpdateCubit, UpdateState>(
    'asks at most once in 20 hours',
    setUp: () => store.lastUpdateCheck = now.subtract(const Duration(hours: 19)),
    build: cubit,
    act: (c) => c.checkDaily(),
    expect: () => <UpdateState>[],
    verify: (_) => expect(source.calls, 0),
  );

  blocTest<UpdateCubit, UpdateState>(
    'stays quiet when up to date, unless asked',
    setUp: () => source.release = releaseOf('0.1.0'),
    build: cubit,
    act: (c) async {
      await c.checkDaily();
      await c.checkNow();
    },
    expect: () => const [UpdateChecking(), UpdateIdle(), UpdateChecking(), UpdateLatest()],
  );

  blocTest<UpdateCubit, UpdateState>(
    'a failed check is shown only when asked',
    setUp: () => source.error = const HttpException('offline'),
    build: cubit,
    act: (c) async {
      await c.checkDaily();
      await c.checkNow();
    },
    expect: () => const [UpdateChecking(), UpdateIdle(), UpdateChecking(), UpdateFailed()],
  );

  blocTest<UpdateCubit, UpdateState>(
    'not now hides the card',
    setUp: () => source.release = releaseOf('0.2.0'),
    build: cubit,
    act: (c) async {
      await c.checkDaily();
      c.dismiss();
    },
    skip: 2,
    expect: () => const [UpdateIdle()],
  );
}
