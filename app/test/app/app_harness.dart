import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:kiyo/app/theme.dart';
import 'package:kiyo/core/content/content.dart';
import 'package:kiyo/core/progress/progress_store.dart';
import 'package:kiyo/core/reminder/reminder.dart';
import 'package:kiyo/core/settings/settings_store.dart';
import 'package:kiyo/features/home/home_page.dart';
import 'package:kiyo/features/settings/cubit/settings_cubit.dart';
import 'package:kiyo/features/settings/settings_page.dart';
import 'package:kiyo/features/update/cubit/update_cubit.dart';
import 'package:kiyo/features/welcome/welcome_page.dart';
import 'package:kiyo/l10n/app_localizations.dart';

import '../support/core_fakes.dart';
import '../support/fakes.dart';

/// Home, the welcome and Settings in a shell like KiyoApp's, over in-memory fakes and the real packed lessons (or
/// [content] when given). The lesson, letter set and review pages are stand-ins that show where Home sent the
/// learner, so these screens are tested apart from the player.
class Screens {
  Screens({
    FakeSettingsStore? store,
    FakeProgressStore? progress,
    FakeReminder? reminder,
    FakeUpdateSource? updates,
    FakeApkDownloads? downloads,
    ContentRepository? content,
    this.updatesOn = false,
  }) : store = store ?? FakeSettingsStore(),
       progress = progress ?? FakeProgressStore(),
       reminder = reminder ?? FakeReminder(),
       updates = updates ?? FakeUpdateSource(),
       downloads = downloads ?? FakeApkDownloads(),
       content = content ?? AssetContentRepository(bundle: FreshAssets());

  final FakeSettingsStore store;
  final FakeProgressStore progress;
  final FakeReminder reminder;
  final FakeUpdateSource updates;
  final FakeApkDownloads downloads;
  final installer = FakeApkInstaller();
  final bool updatesOn;
  final ContentRepository content;
  final key = GlobalKey();
  late GoRouter router;

  /// The stand-in pages say this, then the lesson or set id, or nothing.
  static const opened = 'opened';

  Widget build({String at = '/', bool dark = false}) {
    router = GoRouter(
      initialLocation: at,
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const HomePage(),
          routes: [
            GoRoute(path: 'settings', builder: (context, state) => const SettingsPage()),
            GoRoute(
              path: 'lesson/:id',
              builder: (context, state) => _StandIn('$opened lesson ${state.pathParameters['id']}'),
            ),
            GoRoute(
              path: 'letters/:id',
              builder: (context, state) => _StandIn('$opened letters ${state.pathParameters['id']}'),
            ),
            GoRoute(path: 'review', builder: (context, state) => const _StandIn('$opened review')),
          ],
        ),
        GoRoute(path: '/welcome', builder: (context, state) => const WelcomePage()),
      ],
    );
    addTearDown(router.dispose);
    return RepaintBoundary(
      key: key,
      child: MultiRepositoryProvider(
        providers: [
          RepositoryProvider<SettingsStore>.value(value: store),
          RepositoryProvider<ContentRepository>.value(value: content),
          RepositoryProvider<ProgressStore>.value(value: progress),
          RepositoryProvider<Reminder>.value(value: reminder),
        ],
        child: MultiBlocProvider(
          providers: [
            BlocProvider(create: (_) => SettingsCubit(store)),
            BlocProvider(
              create: (_) => UpdateCubit(
                source: updates,
                downloads: downloads,
                installer: installer,
                store: store,
                installed: 1000,
                enabled: updatesOn,
              )..start(),
            ),
          ],
          child: BlocBuilder<SettingsCubit, Locale>(
            builder: (context, locale) => MaterialApp.router(
              debugShowCheckedModeBanner: false,
              locale: locale,
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              theme: dark ? KiyoTheme.dark() : KiyoTheme.light(),
              routerConfig: router,
            ),
          ),
        ),
      ),
    );
  }

  String get location => router.routeInformationProvider.value.uri.toString();
}

class _StandIn extends StatelessWidget {
  const _StandIn(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(), body: Text(text));
}

/// The app's assets without rootBundle's string cache: a cached load belongs to the fake clock of the test that
/// started it, and never answers in a later test.
class FreshAssets extends AssetBundle {
  @override
  Future<ByteData> load(String key) => rootBundle.load(key);

  @override
  Future<T> loadStructuredData<T>(String key, Future<T> Function(String value) parser) async =>
      parser(await loadString(key));
}

/// Holds every motion still, as the phone's reduced motion does, so pumpAndSettle can settle with the cast
/// breathing on screen.
void holdStill(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

/// Sizes the test view like a phone, at an optional text scale.
void phoneView(WidgetTester tester, {Size size = const Size(412, 915), double textScale = 1}) {
  tester.view.physicalSize = size * 2;
  tester.view.devicePixelRatio = 2;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

/// A day in the past: a phrase given it is due whenever the test runs.
final longAgo = DateTime(2020);

/// Finishes a lesson in [progress] the way the player does: the lesson with its phrases, and a session.
Future<void> finishLesson(FakeProgressStore progress, String id, {DateTime? at, int phrases = 3}) async {
  final time = at ?? DateTime.now();
  await progress.completeLesson(id, [for (var i = 0; i < phrases; i++) '$id.p$i'], time);
  await progress.recordSession(time);
}

/// Pumps [time] in short frames: pumpAndSettle never settles while the cast breathes.
Future<void> pumpFor(WidgetTester tester, Duration time) async {
  const frame = Duration(milliseconds: 50);
  for (var t = Duration.zero; t < time; t += frame) {
    await tester.pump(frame);
  }
}

/// A reminder that remembers the words it was last scheduled with.
class WordsReminder extends FakeReminder {
  WordsReminder({super.allowed});

  String? title;
  String? body;

  @override
  Future<bool> schedule(int minutes, {required String title, required String body}) {
    this.title = title;
    this.body = body;
    return super.schedule(minutes, title: title, body: body);
  }
}
