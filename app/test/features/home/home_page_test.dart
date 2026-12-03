import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/art/character.dart';
import 'package:kiyo/core/content/content.dart';
import 'package:kiyo/features/home/widgets/home_bar.dart';
import 'package:kiyo/features/home/widgets/review_card.dart';
import 'package:kiyo/features/home/widgets/unit_banner.dart';
import 'package:kiyo/l10n/app_localizations.dart';
import 'package:kiyo/ui/course_node.dart';
import 'package:kiyo/ui/course_path.dart';
import 'package:kiyo/ui/streak_flame.dart';

import '../../app/app_harness.dart';
import '../../support/core_fakes.dart';
import '../../support/fakes.dart';
import '../../support/letters_fixture.dart';
import '../../ui/ui_harness.dart' show loadFonts;

void main() {
  setUpAll(loadFonts);
  final tamil = lookupAppLocalizations(const Locale('ta'));
  final english = lookupAppLocalizations(const Locale('en'));

  List<CourseNodeState> nodes(WidgetTester tester, {bool offstage = false}) => [
    for (final node in tester.widgetList<CourseNode>(find.byType(CourseNode, skipOffstage: !offstage))) node.state,
  ];

  Future<Screens> show(
    WidgetTester tester, {
    FakeProgressStore? progress,
    FakeSettingsStore? store,
    ContentRepository? content,
  }) async {
    phoneView(tester);
    holdStill(tester);
    final screens = Screens(progress: progress, store: store, content: content);
    await tester.pumpWidget(screens.build());
    await tester.pumpAndSettle();
    return screens;
  }

  /// The course path's stop ids, as the content Home shows reads them.
  Future<List<String>> pathOf(Screens screens) async => [
    for (final item in (await screens.content.course()).path) item.id,
  ];

  testWidgets('a new learner sees lesson 1 open and the rest locked', (tester) async {
    final screens = await show(tester);
    final stops = (await pathOf(screens)).length;
    // Home builds a unit's stretch of the path as it scrolls into view: compare the stops it has built.
    final built = nodes(tester, offstage: true);
    expect(built, isNotEmpty);
    expect(built, [CourseNodeState.current, for (var i = 1; i < stops; i++) CourseNodeState.locked].take(built.length));
    final card = find.byType(CourseCallout);
    expect(find.descendant(of: card, matching: find.text(tamil.homeLesson(1))), findsOneWidget);
    expect(find.text(tamil.unitFirstWords), findsOneWidget);
    expect(find.text(tamil.homeUnit(1)), findsOneWidget);
    expect(find.byType(ReviewCard), findsNothing);
    expect(find.byType(KiyoCharacter), findsOneWidget);
  });

  testWidgets('once the stops before it are done the next lesson opens, and Start opens it', (tester) async {
    final screens = await show(tester);
    final path = await pathOf(screens);
    final at = path.indexOf('about-me');
    // Lesson 1, and any letter set between it and lesson 2.
    for (final id in path.take(at)) {
      await finishLesson(screens.progress, id);
    }
    await tester.pumpAndSettle();
    final built = nodes(tester, offstage: true);
    expect(built.length, greaterThan(at));
    expect(
      built,
      [
        for (var i = 0; i < at; i++) CourseNodeState.done,
        CourseNodeState.current,
        for (var i = at + 1; i < path.length; i++) CourseNodeState.locked,
      ].take(built.length),
    );
    final card = find.byType(CourseCallout);
    expect(find.descendant(of: card, matching: find.text(tamil.homeLesson(2))), findsOneWidget);

    await tester.tap(find.descendant(of: card, matching: find.text(tamil.homeStart)));
    await tester.pumpAndSettle();
    expect(screens.location, '/lesson/about-me');
    expect(find.text('${Screens.opened} lesson about-me'), findsOneWidget);
  });

  testWidgets('a done lesson opens again; a locked one does not', (tester) async {
    final progress = FakeProgressStore();
    await finishLesson(progress, 'hello');
    final screens = await show(tester, progress: progress);
    await tester.tap(find.byType(CourseNode).at(3), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(screens.location, '/');
    await tester.tap(find.byType(CourseNode).first);
    await tester.pumpAndSettle();
    expect(screens.location, '/lesson/hello');
  });

  testWidgets('due phrases put a review entry above the path', (tester) async {
    final progress = FakeProgressStore();
    await finishLesson(progress, 'hello', at: DateTime.now().subtract(const Duration(days: 2)), phrases: 9);
    final screens = await show(tester, progress: progress);
    final review = find.byType(ReviewCard);
    expect(review, findsOneWidget);
    expect(find.descendant(of: review, matching: find.text(tamil.homePhrases(9))), findsOneWidget);
    expect(tester.getRect(review).bottom, lessThan(tester.getRect(find.byType(CoursePath)).top));
    expect(tester.getRect(review).top, greaterThan(tester.getRect(find.byType(UnitBanner)).bottom));

    await tester.tap(review);
    await tester.pumpAndSettle();
    expect(screens.location, '/review');
  });

  testWidgets('the streak and the goal ring show today', (tester) async {
    final progress = FakeProgressStore();
    final now = DateTime.now();
    for (final days in [2, 1, 0]) {
      await progress.recordSession(now.subtract(Duration(days: days)));
    }
    await show(tester, progress: progress, store: FakeSettingsStore(dailyGoal: 2));
    final flame = tester.widget<StreakFlame>(find.byType(StreakFlame));
    expect((flame.count, flame.lit), (3, true));
    expect(tester.widget<GoalRing>(find.byType(GoalRing)).value, 0.5);
    expect(find.byTooltip(tamil.homeStreak(3)), findsOneWidget);
    expect(find.byTooltip(tamil.homeGoal(1, 2)), findsOneWidget);
    expect(find.byIcon(Icons.flag_rounded), findsOneWidget);
  });

  testWidgets('a streak from yesterday stays unlit until today has a session; a met goal shows a tick', (tester) async {
    final progress = FakeProgressStore();
    await progress.recordSession(DateTime.now().subtract(const Duration(days: 1)));
    await show(tester, progress: progress);
    final flame = tester.widget<StreakFlame>(find.byType(StreakFlame));
    expect((flame.count, flame.lit), (1, false));

    await progress.recordSession(DateTime.now());
    await tester.pumpAndSettle();
    expect(tester.widget<StreakFlame>(find.byType(StreakFlame)).lit, isTrue);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
  });

  testWidgets('a lesson finished on top of Home shows once Home is back', (tester) async {
    phoneView(tester);
    final screens = Screens();
    await tester.pumpWidget(screens.build());
    await pumpFor(tester, const Duration(seconds: 1));
    await tester.tap(find.text(tamil.homeStart));
    await pumpFor(tester, const Duration(seconds: 1));
    expect(screens.location, '/lesson/hello');

    await finishLesson(screens.progress, 'hello');
    await pumpFor(tester, const Duration(milliseconds: 300));
    // Held while covered, so the unlock plays in view.
    expect(nodes(tester, offstage: true).take(2), [CourseNodeState.current, CourseNodeState.locked]);

    screens.router.pop();
    await tester.pump();
    await tester.pump();
    expect(nodes(tester).take(2), [CourseNodeState.done, CourseNodeState.current]);
    expect(tester.widget<StreakFlame>(find.byType(StreakFlame)).count, 1);
    await pumpFor(tester, const Duration(seconds: 2));
  });

  testWidgets('Settings sits in the bar', (tester) async {
    final screens = await show(tester);
    expect(find.descendant(of: find.byType(HomeBar), matching: find.byTooltip(tamil.settingsTitle)), findsOneWidget);
    await tester.tap(find.byTooltip(tamil.settingsTitle));
    await tester.pumpAndSettle();
    expect(screens.location, '/settings');
  });

  testWidgets('speaks English when asked', (tester) async {
    await show(tester, store: FakeSettingsStore(language: 'en'));
    expect(find.text(english.unitFirstWords), findsOneWidget);
    expect(find.text('Hello, thanks and sorry'), findsOneWidget);
    expect(find.text(english.homeStart), findsOneWidget);
  });

  for (final language in ['ta', 'en']) {
    testWidgets('fits with double text in $language', (tester) async {
      phoneView(tester, textScale: 2);
      holdStill(tester);
      final progress = FakeProgressStore();
      await finishLesson(progress, 'hello', at: DateTime.now().subtract(const Duration(days: 2)), phrases: 9);
      final screens = Screens(
        progress: progress,
        store: FakeSettingsStore(language: language),
      );
      await tester.pumpWidget(screens.build());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      // Everything on the way down is reachable.
      for (final finder in [find.byType(ReviewCard), find.byType(CourseCallout), find.byType(CourseNode).last]) {
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    });
  }

  testWidgets('Kavya greets from the banner while motion is on', (tester) async {
    phoneView(tester);
    await tester.pumpWidget(Screens().build());
    await pumpFor(tester, const Duration(milliseconds: 600));
    expect(find.byType(KiyoCharacter), findsOneWidget);
    expect(tester.hasRunningAnimations, isTrue);
  });

  group('with letter sets', () {
    late AssetContentRepository letters;
    final stops = LettersFixture.path.length;

    setUpAll(() async => letters = await lettersContent());

    Finder node(int i) => find.byType(CourseNode, skipOffstage: false).at(i);

    Future<FakeProgressStore> afterHello() async {
      final progress = FakeProgressStore();
      await finishLesson(progress, 'hello');
      return progress;
    }

    Future<void> tapNode(WidgetTester tester, int i) async {
      await tester.ensureVisible(node(i));
      await tester.pumpAndSettle();
      await tester.tap(node(i), warnIfMissed: false);
      await tester.pumpAndSettle();
    }

    testWidgets('a set opens after the lesson before it, its node showing its first letter', (tester) async {
      final screens = await show(tester, progress: await afterHello(), content: letters);
      expect(nodes(tester, offstage: true), [
        CourseNodeState.done,
        CourseNodeState.current,
        for (var i = 2; i < stops; i++) CourseNodeState.locked,
      ]);
      expect(tester.widget<CourseNode>(node(1)).letter, 'a');
      expect(find.descendant(of: node(1), matching: find.text('a')), findsOneWidget);
      final card = find.byType(CourseCallout);
      for (final line in [tamil.homeLetterSet(1), 'ta First letters', tamil.homeLetters(6)]) {
        expect(
          find.descendant(of: card, matching: find.text(line)),
          findsOneWidget,
          reason: line,
        );
      }

      await tester.tap(find.descendant(of: card, matching: find.text(tamil.homeStart)));
      await tester.pumpAndSettle();
      expect(screens.location, '/letters/${LettersFixture.first}');
      expect(find.text('${Screens.opened} letters ${LettersFixture.first}'), findsOneWidget);
    });

    testWidgets("the lesson after a set waits for it; the set's node opens the set", (tester) async {
      final screens = await show(tester, progress: await afterHello(), content: letters);
      await tapNode(tester, 2);
      expect(screens.location, '/');
      await tapNode(tester, 1);
      expect(screens.location, '/letters/${LettersFixture.first}');
    });

    testWidgets('a finished set shows its tick, opens again, and the lesson after it opens', (tester) async {
      final progress = await afterHello();
      progress.done.add(LettersFixture.first);
      final screens = await show(tester, progress: progress, content: letters);
      expect(nodes(tester, offstage: true).take(4), [
        CourseNodeState.done,
        CourseNodeState.done,
        CourseNodeState.current,
        CourseNodeState.locked,
      ]);
      expect(find.descendant(of: node(1), matching: find.text('a')), findsNothing);
      expect(
        find.descendant(of: node(3), matching: find.text('g')),
        findsNothing,
        reason: 'locked: the padlock',
      );
      final card = find.byType(CourseCallout);
      expect(find.descendant(of: card, matching: find.text(tamil.homeLesson(2))), findsOneWidget);
      await tapNode(tester, 1);
      expect(screens.location, '/letters/${LettersFixture.first}');
    });

    testWidgets('speaks English when asked', (tester) async {
      await show(
        tester,
        progress: await afterHello(),
        store: FakeSettingsStore(language: 'en'),
        content: letters,
      );
      final card = find.byType(CourseCallout);
      for (final line in [english.homeLetterSet(1), 'First letters', english.homeLetters(6)]) {
        expect(
          find.descendant(of: card, matching: find.text(line)),
          findsOneWidget,
          reason: line,
        );
      }
    });

    for (final language in ['ta', 'en']) {
      testWidgets('fits with double text in $language', (tester) async {
        phoneView(tester, textScale: 2);
        holdStill(tester);
        final screens = Screens(
          progress: await afterHello(),
          store: FakeSettingsStore(language: language),
          content: letters,
        );
        await tester.pumpWidget(screens.build());
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        for (final finder in [find.byType(CourseCallout), node(1), node(stops - 1)]) {
          await tester.ensureVisible(finder);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      });
    }
  });
}
