import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:kiyo/app/theme.dart';
import 'package:kiyo/core/audio/clip_player.dart';
import 'package:kiyo/core/content/content.dart';
import 'package:kiyo/core/feedback/feedback.dart';
import 'package:kiyo/core/progress/progress_store.dart';
import 'package:kiyo/core/reminder/reminder.dart';
import 'package:kiyo/core/report/report_mistake.dart';
import 'package:kiyo/core/settings/settings_store.dart';
import 'package:kiyo/core/speech/speech_check.dart';
import 'package:kiyo/core/update/apk_downloads.dart';
import 'package:kiyo/core/update/apk_installer.dart';
import 'package:kiyo/core/update/updates.dart';
import 'package:kiyo/features/home/home_page.dart';
import 'package:kiyo/features/lesson/lesson_page.dart';
import 'package:kiyo/features/lesson/review_page.dart';
import 'package:kiyo/features/letters/letter_set_page.dart';
import 'package:kiyo/features/settings/cubit/settings_cubit.dart';
import 'package:kiyo/features/settings/settings_page.dart';
import 'package:kiyo/features/update/cubit/update_cubit.dart';
import 'package:kiyo/features/welcome/welcome_page.dart';
import 'package:kiyo/l10n/app_localizations.dart';

/// The app: its dependencies, provided to every screen, the routes, and the theme in the learner's language.
class KiyoApp extends StatefulWidget {
  const KiyoApp({
    super.key,
    required this.store,
    required this.updates,
    required this.downloads,
    required this.installer,
    required this.content,
    required this.progress,
    required this.clips,
    required this.feedback,
    required this.reminder,
    required this.speech,
    this.reporter = const MistakeReporter(),
    this.installed = installedBuild,
    this.updatesOn = false,
  });

  final SettingsStore store;
  final UpdateSource updates;
  final ApkDownloads downloads;
  final ApkInstaller installer;
  final ContentRepository content;
  final ProgressStore progress;
  final ClipPlayer clips;
  final FeedbackPlayer feedback;
  final Reminder reminder;
  final SpeechCheck speech;
  final MistakeReporter reporter;
  final int installed;

  /// Whether this build looks for new releases (see [updatesEnabled]).
  final bool updatesOn;

  @override
  State<KiyoApp> createState() => _KiyoAppState();
}

/// A lesson, a letter set or a review, which an update's installer must not interrupt: it restarts Kiyo.
bool inSession(Uri location) => const {'lesson', 'letters', 'review'}.contains(location.pathSegments.firstOrNull);

class _KiyoAppState extends State<KiyoApp> {
  late final GoRouter _router = GoRouter(
    // The welcome comes first, once.
    redirect: (context, state) {
      final welcoming = state.matchedLocation == '/welcome';
      if (!widget.store.welcomed) return welcoming ? null : '/welcome';
      return welcoming ? '/' : null;
    },
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const HomePage(),
        routes: [
          GoRoute(path: 'settings', builder: (context, state) => const SettingsPage()),
          GoRoute(
            path: 'lesson/:id',
            builder: (context, state) => LessonPage(lessonId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: 'letters/:id',
            builder: (context, state) => LetterSetPage(setId: state.pathParameters['id']!),
          ),
          GoRoute(path: 'review', builder: (context, state) => const ReviewPage()),
        ],
      ),
      GoRoute(path: '/welcome', builder: (context, state) => const WelcomePage()),
    ],
  );

  late final UpdateCubit _updates = UpdateCubit(
    source: widget.updates,
    downloads: widget.downloads,
    installer: widget.installer,
    store: widget.store,
    installed: widget.installed,
    enabled: widget.updatesOn,
  );

  @override
  void initState() {
    super.initState();
    unawaited(_updates.start());
    // The delegate tells of every move, pops included.
    _router.routerDelegate.addListener(_routeChanged);
  }

  void _routeChanged() =>
      _updates.sessionChanged(inSession: inSession(_router.routerDelegate.currentConfiguration.uri));

  @override
  void dispose() {
    _router.routerDelegate.removeListener(_routeChanged);
    unawaited(_updates.close());
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<SettingsStore>.value(value: widget.store),
        RepositoryProvider<UpdateSource>.value(value: widget.updates),
        RepositoryProvider<ContentRepository>.value(value: widget.content),
        RepositoryProvider<ProgressStore>.value(value: widget.progress),
        RepositoryProvider<ClipPlayer>.value(value: widget.clips),
        RepositoryProvider<FeedbackPlayer>.value(value: widget.feedback),
        RepositoryProvider<Reminder>.value(value: widget.reminder),
        RepositoryProvider<MistakeReporter>.value(value: widget.reporter),
        RepositoryProvider<SpeechCheck>.value(value: widget.speech),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => SettingsCubit(widget.store)),
          BlocProvider.value(value: _updates),
        ],
        child: BlocBuilder<SettingsCubit, Locale>(
          builder: (context, locale) => MaterialApp.router(
            debugShowCheckedModeBanner: false,
            onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
            locale: locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            theme: KiyoTheme.light(),
            darkTheme: KiyoTheme.dark(),
            routerConfig: _router,
          ),
        ),
      ),
    );
  }
}
