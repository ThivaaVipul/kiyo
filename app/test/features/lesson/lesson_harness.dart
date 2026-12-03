import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:kiyo/app/theme.dart';
import 'package:kiyo/art/cast.dart';
import 'package:kiyo/art/scene.dart';
import 'package:kiyo/core/audio/clip_player.dart';
import 'package:kiyo/core/content/content.dart';
import 'package:kiyo/core/feedback/feedback.dart';
import 'package:kiyo/core/progress/progress_store.dart';
import 'package:kiyo/core/report/report_mistake.dart';
import 'package:kiyo/core/settings/settings_store.dart';
import 'package:kiyo/core/speech/speech_check.dart';
import 'package:kiyo/features/lesson/cubit/session_cubit.dart';
import 'package:kiyo/features/lesson/widgets/cast.dart';
import 'package:kiyo/features/lesson/widgets/session_view.dart';
import 'package:kiyo/l10n/app_localizations.dart';

import '../../support/art_harness.dart';
import '../../support/core_fakes.dart';
import '../../support/fakes.dart';

/// Everything a session reads from the widget tree, as fakes, with the packed lessons.
class SessionDeps {
  SessionDeps({required this.content, this.reporter = const MistakeReporter(to: ''), FakeSpeechCheck? speech})
    : settings = FakeSettingsStore(sound: false, vibration: false),
      speech = speech ?? FakeSpeechCheck(offer: false) {
    feedback = FeedbackPlayer(settings: settings, newSound: FakeSound.new);
  }

  final ContentRepository content;
  final MistakeReporter reporter;
  final FakeSettingsStore settings;
  final FakeSpeechCheck speech;
  final progress = FakeProgressStore();
  final player = FakeClipPlayer();
  late final FeedbackPlayer feedback;

  Widget provide(Widget child) => MultiRepositoryProvider(
    providers: [
      RepositoryProvider<ContentRepository>.value(value: content),
      RepositoryProvider<ProgressStore>.value(value: progress),
      RepositoryProvider<ClipPlayer>.value(value: player),
      RepositoryProvider<FeedbackPlayer>.value(value: feedback),
      RepositoryProvider<SettingsStore>.value(value: settings),
      RepositoryProvider<MistakeReporter>.value(value: reporter),
      RepositoryProvider<SpeechCheck>.value(value: speech),
    ],
    child: child,
  );
}

/// The packed course, read ahead so sessions load it at once, and every scene and character drawn.
Future<AssetContentRepository> loadCourse() async {
  final content = AssetContentRepository();
  final course = await content.course();
  for (final entry in course.lessons) {
    await content.lesson(entry.id);
  }
  for (final id in castRigs.keys) {
    await CastArt.load(id);
  }
  for (final id in sceneLayers.keys) {
    await SceneArt.load(id);
  }
  return content;
}

/// Shows [page] as the app does, under a router whose home is a plain 'home' line, on a phone of
/// [size] logical pixels; [still] asks for reduced motion and [dark] for the night theme.
Future<void> showSession(
  WidgetTester tester,
  SessionDeps deps,
  String location,
  Widget Function(GoRouterState state) page, {
  Locale locale = const Locale('ta'),
  double textScale = 1,
  bool still = true,
  bool dark = false,
  Size size = const Size(412, 915),
}) async {
  usePhone(tester, size);
  final router = GoRouter(
    initialLocation: location,
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const Scaffold(body: Text('home')),
        routes: [GoRoute(path: location.substring(1), builder: (context, state) => page(state))],
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    deps.provide(
      RepaintBoundary(
        key: captureKey,
        child: MaterialApp.router(
          debugShowCheckedModeBanner: false,
          theme: dark ? KiyoTheme.dark() : KiyoTheme.light(),
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: still, textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          routerConfig: router,
        ),
      ),
    ),
  );
  await tester.pump();
}

/// The session's cubit on screen.
SessionCubit sessionOf(WidgetTester tester) => tester.element(find.byType(SessionView)).read<SessionCubit>();
