import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:kiyo/app/app.dart';
import 'package:kiyo/core/audio/clip_player.dart';
import 'package:kiyo/core/content/content.dart';
import 'package:kiyo/core/feedback/feedback.dart';
import 'package:kiyo/core/progress/progress_store.dart';
import 'package:kiyo/core/reminder/reminder.dart';
import 'package:kiyo/core/report/report_mistake.dart';
import 'package:kiyo/core/settings/settings_store.dart';
import 'package:kiyo/features/home/home_page.dart';
import 'package:kiyo/features/home/widgets/review_card.dart';
import 'package:kiyo/features/lesson/lesson_page.dart';
import 'package:kiyo/features/lesson/review_page.dart';
import 'package:kiyo/features/letters/letter_set_page.dart';
import 'package:kiyo/features/welcome/welcome_page.dart';
import 'package:kiyo/l10n/app_localizations.dart';

import '../support/core_fakes.dart';
import '../support/fakes.dart';
import '../ui/ui_harness.dart' show loadFonts;
import 'app_harness.dart';

/// The real app over fakes and the real lessons.
class _App {
  _App({bool welcomed = true, FakeUpdateSource? updates})
    : store = FakeSettingsStore(welcomed: welcomed),
      updates = updates ?? FakeUpdateSource();

  final FakeSettingsStore store;
  final FakeUpdateSource updates;
  final downloads = FakeApkDownloads();
  final installer = FakeApkInstaller();
  final progress = FakeProgressStore();
  final clips = FakeClipPlayer();
  final reminder = FakeReminder();
  final speech = FakeSpeechCheck(offer: false);
  final content = AssetContentRepository(bundle: FreshAssets());
  final reporter = const MistakeReporter(to: 'reports@example.com');
  late final feedback = FeedbackPlayer(settings: store, newSound: FakeSound.new);

  Widget build({bool updatesOn = false}) => KiyoApp(
    store: store,
    updates: updates,
    downloads: downloads,
    installer: installer,
    content: content,
    progress: progress,
    clips: clips,
    feedback: feedback,
    reminder: reminder,
    speech: speech,
    reporter: reporter,
    installed: 1000,
    updatesOn: updatesOn,
  );
}

void main() {
  late List<PathItem> path;

  setUpAll(() async {
    await loadFonts();
    path = (await AssetContentRepository(bundle: FreshAssets()).course()).path;
  });
  final tamil = lookupAppLocalizations(const Locale('ta'));
  final english = lookupAppLocalizations(const Locale('en'));

  Future<_App> open(WidgetTester tester, {_App? app, bool updatesOn = false}) async {
    phoneView(tester);
    holdStill(tester);
    final opened = app ?? _App();
    await tester.pumpWidget(opened.build(updatesOn: updatesOn));
    await tester.pumpAndSettle();
    return opened;
  }

  GoRouter router(WidgetTester tester, Type page) => GoRouter.of(tester.element(find.byType(page)));

  testWidgets('opens Home in Tamil once welcomed', (tester) async {
    await open(tester);
    expect(find.byType(HomePage), findsOneWidget);
    expect(find.text(tamil.unitFirstWords), findsOneWidget);
  });

  testWidgets('the first open goes to the welcome, and only once', (tester) async {
    final app = await open(tester, app: _App(welcomed: false));
    expect(find.byType(WelcomePage), findsOneWidget);
    // Nothing gets past it, not even a link straight to a lesson.
    router(tester, WelcomePage).go('/lesson/hello');
    await tester.pumpAndSettle();
    expect(find.byType(WelcomePage), findsOneWidget);
    expect(find.byType(LessonPage), findsNothing);

    await tester.tap(find.text(tamil.languageTamil));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(tamil.welcomeSkip));
    await tester.tap(find.text(tamil.welcomeSkip));
    await tester.pumpAndSettle();
    expect(app.store.welcomed, isTrue);
    expect(find.byType(HomePage), findsOneWidget);

    router(tester, HomePage).go('/welcome');
    await tester.pumpAndSettle();
    expect(find.byType(WelcomePage), findsNothing);
    expect(find.byType(HomePage), findsOneWidget);
  });

  testWidgets('every screen gets the app dependencies', (tester) async {
    final app = await open(tester);
    final context = tester.element(find.byType(HomePage));
    expect(context.read<SettingsStore>(), same(app.store));
    expect(context.read<ContentRepository>(), same(app.content));
    expect(context.read<ProgressStore>(), same(app.progress));
    expect(context.read<ClipPlayer>(), same(app.clips));
    expect(context.read<FeedbackPlayer>(), same(app.feedback));
    expect(context.read<Reminder>(), same(app.reminder));
    expect(context.read<MistakeReporter>(), same(app.reporter));
  });

  testWidgets('Start opens the lesson, and Home is under it', (tester) async {
    await open(tester);
    await tester.tap(find.text(tamil.homeStart));
    await pumpFor(tester, const Duration(milliseconds: 600));
    expect(tester.widget<LessonPage>(find.byType(LessonPage)).lessonId, 'hello');
    router(tester, LessonPage).pop();
    await pumpFor(tester, const Duration(seconds: 2));
    expect(find.byType(LessonPage), findsNothing);
    expect(find.byType(HomePage), findsOneWidget);
  });

  testWidgets('the review entry opens the review', (tester) async {
    final app = _App();
    await finishLesson(app.progress, 'hello', at: DateTime.now().subtract(const Duration(days: 2)));
    await open(tester, app: app);
    await tester.tap(find.byType(ReviewCard));
    await pumpFor(tester, const Duration(milliseconds: 600));
    expect(find.byType(ReviewPage), findsOneWidget);
    router(tester, ReviewPage).pop();
    await pumpFor(tester, const Duration(seconds: 2));
    expect(find.byType(HomePage), findsOneWidget);
  });

  testWidgets('switches to English in Settings', (tester) async {
    await open(tester);
    await tester.tap(find.byTooltip(tamil.settingsTitle));
    await tester.pumpAndSettle();
    await tester.tap(find.text(english.languageEnglish));
    await tester.pumpAndSettle();
    expect(find.text(english.settingsTitle), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text(english.unitFirstWords), findsOneWidget);
  });

  testWidgets('shows a newer release on Home', (tester) async {
    await open(
      tester,
      app: _App(updates: FakeUpdateSource(release: releaseOf('0.2.0'))),
      updatesOn: true,
    );
    expect(find.text(tamil.updateReady('0.2.0')), findsOneWidget);
    await tester.tap(find.text(tamil.updateDismiss));
    await tester.pumpAndSettle();
    expect(find.text(tamil.updateReady('0.2.0')), findsNothing);
  });

  testWidgets('Update on Home downloads the release and opens the installer', (tester) async {
    final app = await open(
      tester,
      app: _App(updates: FakeUpdateSource(release: releaseOf('0.2.0'))),
      updatesOn: true,
    );
    expect(app.downloads.cleanedUpTo, [1000]);
    await tester.tap(find.text(tamil.updateAction));
    await tester.pumpAndSettle();
    expect(app.installer.opened, ['updates/kiyo-0.2.0-arm64.apk']);
    expect(find.text(tamil.updateInstallReady('0.2.0')), findsOneWidget);
  });

  testWidgets("a letter set's link opens its session, and Home is under it", (tester) async {
    await open(tester);
    router(tester, HomePage).go('/letters/letters-1');
    await pumpFor(tester, const Duration(milliseconds: 600));
    expect(tester.widget<LetterSetPage>(find.byType(LetterSetPage)).setId, 'letters-1');
    router(tester, LetterSetPage).pop();
    await pumpFor(tester, const Duration(seconds: 2));
    expect(find.byType(LetterSetPage), findsNothing);
    expect(find.byType(HomePage), findsOneWidget);
  });

  test('lessons, letter sets and reviews are sessions; Home and Settings are not', () {
    expect(inSession(Uri.parse('/lesson/hello')), isTrue);
    expect(inSession(Uri.parse('/letters/letters-1')), isTrue);
    expect(inSession(Uri.parse('/review')), isTrue);
    for (final location in ['/', '/settings', '/welcome']) {
      expect(inSession(Uri.parse(location)), isFalse, reason: location);
    }
  });

  for (final session in [LessonPage, LetterSetPage, ReviewPage]) {
    testWidgets('an update checked during a $session opens the installer back on Home, once', (tester) async {
      final app = _App(updates: FakeUpdateSource(release: releaseOf('0.2.0')));
      await finishLesson(app.progress, 'hello', at: DateTime.now().subtract(const Duration(days: 2)));
      if (session != ReviewPage) {
        // Start opens the first stop of the session's kind after lesson 1, once the stops before it are done.
        final kind = session == LessonPage ? PathKind.lesson : PathKind.letters;
        final next = path.indexWhere((item) => item.kind == kind, 1);
        app.progress.done.addAll([for (final item in path.sublist(1, next)) item.id]);
      }
      await open(tester, app: app, updatesOn: true);
      app.downloads.hold = Completer<void>();
      await tester.tap(find.text(tamil.updateAction));
      await tester.pump();

      Future<void> enter() async {
        final entry = session == ReviewPage ? find.byType(ReviewCard) : find.text(tamil.homeStart);
        await tester.ensureVisible(entry);
        await tester.pumpAndSettle();
        await tester.tap(entry);
        await pumpFor(tester, const Duration(milliseconds: 600));
        expect(find.byType(session), findsOneWidget);
      }

      Future<void> leave() async {
        router(tester, session).pop();
        await pumpFor(tester, const Duration(seconds: 2));
        expect(find.byType(HomePage), findsOneWidget);
      }

      await enter();
      app.downloads.hold!.complete();
      await pumpFor(tester, const Duration(milliseconds: 600));
      expect(app.installer.opened, isEmpty);

      await leave();
      expect(app.installer.opened, ['updates/kiyo-0.2.0-arm64.apk']);

      // Back from the installer without installing: the banner offers Install, and no session opens it again.
      final installReady = find.text(tamil.updateInstallReady('0.2.0'));
      await tester.scrollUntilVisible(
        installReady,
        -200,
        scrollable: find.descendant(of: find.byType(HomePage), matching: find.byType(Scrollable)).first,
      );
      expect(installReady, findsOneWidget);
      await enter();
      await leave();
      expect(app.installer.opened, hasLength(1));
    });
  }

  for (final scale in [1.0, 2.0]) {
    testWidgets('Home and Settings fit at text scale $scale', (tester) async {
      phoneView(tester, size: const Size(360, 640), textScale: scale);
      holdStill(tester);
      await tester.pumpWidget(_App(updates: FakeUpdateSource(release: releaseOf('0.2.0'))).build(updatesOn: true));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip(tamil.settingsTitle));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
