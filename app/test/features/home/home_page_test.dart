import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/art/character.dart';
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
import '../../ui/ui_harness.dart' show loadFonts;

void main() {
  setUpAll(loadFonts);
  final tamil = lookupAppLocalizations(const Locale('ta'));
  final english = lookupAppLocalizations(const Locale('en'));

  List<CourseNodeState> nodes(WidgetTester tester, {bool offstage = false}) => [
    for (final node in tester.widgetList<CourseNode>(find.byType(CourseNode, skipOffstage: !offstage))) node.state,
  ];

  Future<Screens> show(WidgetTester tester, {FakeProgressStore? progress, FakeSettingsStore? store}) async {
    phoneView(tester);
    holdStill(tester);
    final screens = Screens(progress: progress, store: store);
    await tester.pumpWidget(screens.build());
    await tester.pumpAndSettle();
    return screens;
  }

  testWidgets('a new learner sees lesson 1 open and the rest locked', (tester) async {
    await show(tester);
    expect(nodes(tester), [
      CourseNodeState.current,
      CourseNodeState.locked,
      CourseNodeState.locked,
      CourseNodeState.locked,
    ]);
    final card = find.byType(CourseCallout);
    expect(find.descendant(of: card, matching: find.text(tamil.homeLesson(1))), findsOneWidget);
    expect(find.text(tamil.unitFirstWords), findsOneWidget);
    expect(find.text(tamil.homeUnit(1)), findsOneWidget);
    expect(find.byType(ReviewCard), findsNothing);
    expect(find.byType(KiyoCharacter), findsOneWidget);
  });

  testWidgets('after lesson 1 the next one opens, and Start opens it', (tester) async {
    final progress = FakeProgressStore();
    await finishLesson(progress, 'hello');
    final screens = await show(tester, progress: progress);
    expect(nodes(tester), [
      CourseNodeState.done,
      CourseNodeState.current,
      CourseNodeState.locked,
      CourseNodeState.locked,
    ]);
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
}
