import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/art/cast.dart';
import 'package:kiyo/core/content/content.dart';
import 'package:kiyo/features/lesson/cubit/session_cubit.dart';
import 'package:kiyo/features/lesson/widgets/cast.dart';
import 'package:kiyo/features/letters/letter_set_page.dart';
import 'package:kiyo/features/letters/widgets/letter_card.dart';
import 'package:kiyo/l10n/app_localizations.dart';

import '../../support/letters_fixture.dart';
import '../../ui/ui_harness.dart';
import '../lesson/lesson_harness.dart';
import '../lesson/session_helpers.dart';

void main() {
  late AssetContentRepository content;
  late LetterSet first;

  setUpAll(() async {
    await loadFonts();
    content = await lettersContent();
    first = await content.letterSet(LettersFixture.first);
    for (final id in castRigs.keys) {
      await CastArt.load(id);
    }
  });

  Future<SessionDeps> showSet(
    WidgetTester tester, {
    String id = LettersFixture.first,
    Locale locale = const Locale('ta'),
    double textScale = 1,
  }) async {
    final deps = SessionDeps(content: content);
    await showSession(
      tester,
      deps,
      '/letters/$id',
      (_) => LetterSetPage(setId: id),
      locale: locale,
      textScale: textScale,
    );
    await tester.pumpAndSettle();
    return deps;
  }

  LetterCard card(WidgetTester tester) => tester.widget<LetterCard>(find.byType(LetterCard));

  Future<void> tapContinue(WidgetTester tester, AppLocalizations l) async {
    await tester.tap(find.text(l.lessonContinue));
    await tester.pumpAndSettle();
  }

  for (final language in ['ta', 'en']) {
    final l = lookupAppLocalizations(Locale(language));

    group('in $language', () {
      testWidgets('a card per letter with a word that uses it, stepped through quietly with Continue and Back', (
        tester,
      ) async {
        final deps = await showSet(tester, locale: Locale(language));
        expect(card(tester).letter, first.letters.first);
        expect(card(tester).example?.id, '${first.id}.matara');
        expect(find.byKey(const ValueKey('back')), findsNothing, reason: 'nothing before the first card');

        await tapContinue(tester, l);
        expect(card(tester).letter, first.letters[1]);
        expect(find.byTooltip(l.lessonBack), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('back')));
        await tester.pumpAndSettle();
        expect(card(tester).letter, first.letters.first);

        for (var i = 0; i < first.letters.length; i++) {
          await tapContinue(tester, l);
        }
        expect(sessionOf(tester).state.stage, SessionStage.practice);
        expect(deps.player.played, isEmpty, reason: 'letters have no clips');
        expect(deps.progress.answers, isEmpty);
      });

      testWidgets('a whole set ends with the letters learned and the set done', (tester) async {
        final deps = await showSet(tester, locale: Locale(language));
        await finishAll(sessionOf(tester));
        await tester.pumpAndSettle();
        expect(find.text(l.lessonDone), findsOneWidget);
        expect(find.text(l.lettersLearned(first.letters.length)), findsOneWidget);
        expect(find.text(l.lessonStreak(1)), findsOneWidget);
        expect(deps.progress.done, {first.id});
        await tapContinue(tester, l);
        expect(find.text('home'), findsOneWidget);
      });
    });
  }

  testWidgets("a set that can't be read says so and goes back", (tester) async {
    final l = lookupAppLocalizations(const Locale('ta'));
    await showSet(tester, id: 'letters-0');
    expect(find.text(l.lessonFailed), findsOneWidget);
    await tapContinue(tester, l);
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('the cards fit at double text in Tamil', (tester) async {
    final l = lookupAppLocalizations(const Locale('ta'));
    await showSet(tester, textScale: 2);
    for (final letter in first.letters) {
      expect(tester.takeException(), isNull, reason: letter.si);
      expect(card(tester).letter, letter);
      await tapContinue(tester, l);
    }
    expect(tester.takeException(), isNull);
  });
}
