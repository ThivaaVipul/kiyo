import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:kiyo/app/theme.dart';
import 'package:kiyo/core/content/content.dart';
import 'package:kiyo/core/progress/progress_store.dart';
import 'package:kiyo/core/settings/settings_store.dart';
import 'package:kiyo/features/home/cubit/home_cubit.dart';
import 'package:kiyo/features/home/widgets/home_bar.dart';
import 'package:kiyo/features/home/widgets/review_card.dart';
import 'package:kiyo/features/home/widgets/unit_banner.dart';
import 'package:kiyo/features/update/widgets/update_banner.dart';
import 'package:kiyo/l10n/app_localizations.dart';
import 'package:kiyo/ui/course_node.dart';
import 'package:kiyo/ui/course_path.dart';
import 'package:kiyo/ui/kiyo_button.dart';
import 'package:kiyo/ui/whole_word_text.dart';

/// The course path, with the streak, today's goal, and the reviews when some are due.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => HomeCubit(
      content: context.read<ContentRepository>(),
      progress: context.read<ProgressStore>(),
      settings: context.read<SettingsStore>(),
    )..refresh(),
    child: const _HomeView(),
  );
}

class _HomeView extends StatefulWidget {
  const _HomeView();

  @override
  State<_HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<_HomeView> {
  late final AppLifecycleListener _lifecycle;
  final _nextKey = GlobalKey();
  final _reviewKey = GlobalKey();
  bool _onTop = true;
  HomeState? _shown;
  String? _revealed;

  @override
  void initState() {
    super.initState();
    // Reviews fall due and days roll over while the app waits in the background.
    _lifecycle = AppLifecycleListener(onResume: _refresh);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final onTop = ModalRoute.isCurrentOf(context) ?? true;
    if (onTop && !_onTop) _refresh();
    _onTop = onTop;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _refresh() => unawaited(context.read<HomeCubit>().refresh());

  /// Brings what comes next into view when it changes, for a course longer than the screen: the reviews when some
  /// are due, otherwise the next lesson's or letter set's card.
  void _reveal(HomeReady state) {
    final i = state.next;
    final review = state.due > 0;
    final target = review ? 'review' : (i == null ? null : state.stops[i].id);
    if (target == null || target == _revealed) return;
    _revealed = target;
    final key = review ? _reviewKey : _nextKey;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final card = key.currentContext;
      if (card == null || !card.mounted) return;
      unawaited(Scrollable.ensureVisible(card, alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd));
    });
  }

  @override
  Widget build(BuildContext context) {
    final latest = context.watch<HomeCubit>().state;
    // Changes made under a lesson wait until Home is back on top, so the unlock and the streak play in view.
    if (_onTop || _shown == null) _shown = latest;
    final state = _shown!;
    if (state is HomeReady) _reveal(state);
    return Scaffold(
      appBar: HomeBar(day: state is HomeReady ? (streak: state.streak, today: state.today, goal: state.goal) : null),
      body: SafeArea(
        top: false,
        child: switch (state) {
          HomeLoading() => const SizedBox.shrink(),
          HomeFailed() => _Failed(onRetry: _refresh),
          HomeReady() => _Course(state: state, nextKey: _nextKey, reviewKey: _reviewKey),
        },
      ),
    );
  }
}

class _Course extends StatelessWidget {
  const _Course({required this.state, required this.nextKey, required this.reviewKey});

  final HomeReady state;
  final Key nextKey;
  final Key reviewKey;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final next = state.next;
    final units = state.units;
    // The unit being worked through, or the last once every lesson is done.
    final active = next == null ? units.length - 1 : units.indexWhere((unit) => unit.contains(next));
    return ListView(
      // Room above the first banner for Kavya's head.
      padding: const EdgeInsets.fromLTRB(KiyoShape.gutter, 40, KiyoShape.gutter, 40),
      children: [
        const UpdateBanner(),
        for (final (u, unit) in units.indexed) ...[
          if (u > 0) const SizedBox(height: 64),
          UnitBanner(number: u + 1, title: unitTitle(l10n, state.stops[unit.first].unit), guide: u == active),
          if (u == active && state.due > 0) ...[
            const SizedBox(height: 28),
            ReviewCard(key: reviewKey, count: state.due, onStart: () => context.go('/review')),
          ],
          // Clear of the current lesson's glow when it opens the path.
          const SizedBox(height: 40),
          CoursePath(
            steps: [for (final i in unit) _step(l10n, language, i)],
            onOpen: (k) => context.go(_where(state.stops[unit[k]])),
            callout: next != null && unit.contains(next) ? _callout(context, l10n, language, next) : null,
          ),
        ],
      ],
    );
  }

  static String _where(PathStop stop) => switch (stop.kind) {
    PathKind.lesson => '/lesson/${stop.id}',
    PathKind.letters => '/letters/${stop.id}',
  };

  /// How much a stop teaches: its phrases, or its letters.
  static String _size(AppLocalizations l10n, PathStop stop) => switch (stop.kind) {
    PathKind.lesson => l10n.homePhrases(stop.count),
    PathKind.letters => l10n.homeLetters(stop.count),
  };

  CourseStep _step(AppLocalizations l10n, String language, int i) {
    final stop = state.stops[i];
    final status = state.statusOf(i);
    return CourseStep(
      title: stop.title.of(language),
      detail: status == LessonStatus.locked ? null : _size(l10n, stop),
      state: switch (status) {
        LessonStatus.done => CourseNodeState.done,
        LessonStatus.open => CourseNodeState.current,
        LessonStatus.locked => CourseNodeState.locked,
      },
      letter: stop.letter,
    );
  }

  Widget _callout(BuildContext context, AppLocalizations l10n, String language, int i) {
    final stop = state.stops[i];
    return CourseCallout(
      key: nextKey,
      eyebrow: switch (stop.kind) {
        PathKind.lesson => l10n.homeLesson(stop.number),
        PathKind.letters => l10n.homeLetterSet(stop.number),
      },
      title: stop.title.of(language),
      detail: _size(l10n, stop),
      action: l10n.homeStart,
      onAction: () => context.go(_where(stop)),
    );
  }
}

class _Failed extends StatelessWidget {
  const _Failed({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(KiyoShape.gutter),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            WholeWordText(l10n.homeFailed, style: Theme.of(context).textTheme.titleMedium!),
            const SizedBox(height: 16),
            KiyoButton(label: l10n.homeRetry, expand: false, onPressed: onRetry),
          ],
        ),
      ),
    );
  }
}
