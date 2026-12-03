import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kiyo/app/theme.dart';
import 'package:kiyo/core/content/content.dart';
import 'package:kiyo/core/feedback/feedback.dart';
import 'package:kiyo/features/lesson/cubit/session_cubit.dart';
import 'package:kiyo/features/lesson/exercises.dart';
import 'package:kiyo/features/lesson/practice/practice_view.dart';
import 'package:kiyo/l10n/app_localizations.dart';
import 'package:kiyo/ui/feedback_panel.dart';
import 'package:kiyo/ui/kiyo_button.dart';

import '../../../support/art_harness.dart';
import '../../../support/core_fakes.dart';
import '../../../support/fakes.dart';
import '../session_helpers.dart';

/// A real session over the packed lessons, with in-memory progress, a fake clip player and feedback
/// sounds that only count their plays.
class Practice {
  Practice({this.lesson = 'hello', this.seed = 1, this.speech});

  final String lesson;
  final int seed;

  /// Speak and check, for practice with Say questions; none without it.
  final FakeSpeechCheck? speech;
  final progress = FakeProgressStore();
  final clips = FakeClipPlayer();
  final sounds = <FakeSound>[];

  late final SessionCubit cubit = SessionCubit.lesson(
    lessonId: lesson,
    content: AssetContentRepository(),
    progress: progress,
    player: clips,
    feedback: FeedbackPlayer(
      settings: FakeSettingsStore(vibration: false),
      newSound: () {
        final sound = FakeSound();
        sounds.add(sound);
        return sound;
      },
    ),
    speech: speech,
    now: () => DateTime(2026, 12, 2, 9),
    seed: seed,
  );

  SessionState get state => cubit.state;

  /// How often [cue]'s sound has played.
  int plays(Cue cue) => sounds.where((sound) => sound.asset == cue.asset).fold(0, (sum, sound) => sum + sound.plays);

  /// Opens the lesson, its content read for real, and continues through the dialogue and cards.
  Future<void> open(WidgetTester tester) async {
    addTearDown(cubit.close);
    await tester.runAsync(cubit.start);
    await skipToPractice(cubit);
  }

  /// Answers right and continues until the question is a [T] that passes [where].
  Future<T> reach<T extends Exercise>({bool Function(T question)? where}) async {
    while (true) {
      final question = state.current;
      if (question is T && (where == null || where(question))) return question;
      await answer(cubit, right: true);
      await cubit.next();
    }
  }
}

/// The practice stage as a session shows it, in [language] at [textScale], held still unless
/// [motion]; captured under [captureKey].
Widget practiceScreen(SessionCubit cubit, {String language = 'ta', double textScale = 1, bool motion = false}) =>
    RepaintBoundary(
      key: captureKey,
      child: BlocProvider.value(
        value: cubit,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: KiyoTheme.light(),
          locale: Locale(language),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          builder: (context, page) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: !motion, textScaler: TextScaler.linear(textScale)),
            child: page!,
          ),
          home: Scaffold(
            backgroundColor: KiyoColors.light.page,
            body: const SafeArea(bottom: false, child: PracticeView()),
          ),
        ),
      ),
    );

/// The app's words in [language], as the screen shows them.
AppLocalizations wordsIn(String language) => lookupAppLocalizations(Locale(language));

/// The Check button, or null once it has given way to the verdict.
KiyoButton? checkButton(WidgetTester tester) {
  final found = find.descendant(of: find.byKey(const ValueKey('check')), matching: find.byType(KiyoButton));
  return found.evaluate().isEmpty ? null : tester.widget<KiyoButton>(found);
}

/// The verdict on screen, or null before the check.
FeedbackPanel? verdict(WidgetTester tester) {
  final found = find.byType(FeedbackPanel);
  return found.evaluate().isEmpty ? null : tester.widget<FeedbackPanel>(found);
}

/// Option [i] of the question on screen.
Finder option(SessionState state, int i) => find.byKey(ValueKey('option-${state.exercise}-$i'));

/// Tile [i] in the bank of the question on screen.
Finder bankTile(SessionState state, int i) => find.byKey(ValueKey('tile-${state.exercise}-$i'));

/// Tile [i] once placed in the sentence.
Finder placedTile(SessionState state, int i) => find.byKey(ValueKey('placed-${state.exercise}-$i'));
