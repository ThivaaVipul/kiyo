import 'package:kiyo/features/lesson/cubit/session_cubit.dart';
import 'package:kiyo/features/lesson/exercises.dart';

/// The tile indexes that build [build]'s sentence in order.
List<int> rightTiles(BuildSentence build) {
  final order = <int>[];
  for (final word in build.words) {
    order.add(
      [
        for (var t = 0; t < build.tiles.length; t++) t,
      ].firstWhere((t) => build.tiles[t].si == word && !order.contains(t)),
    );
  }
  return order;
}

/// The option or tile order a question takes as right, or a wrong one.
({int? choice, List<int> tiles}) answerOf(Exercise question, {required bool right}) => switch (question) {
  PickMeaning(:final answer, options: List(:final length)) ||
  PickReply(:final answer, options: List(:final length)) ||
  PickLetter(:final answer, options: List(:final length)) ||
  ReadSign(
    :final answer,
    options: List(:final length),
  ) => (choice: right ? answer : (answer + 1) % length, tiles: const []),
  // The tiles as dealt are never in the sentence's order.
  final BuildSentence build => (
    choice: null,
    tiles: right ? rightTiles(build) : [for (var t = 0; t < build.tiles.length; t++) t],
  ),
  SayPhrase() => throw ArgumentError('a Say question is answered by speaking'),
};

/// Answers the current question, right or wrong, and checks it.
Future<void> answer(SessionCubit cubit, {required bool right}) async {
  final (:choice, :tiles) = answerOf(cubit.state.current, right: right);
  if (choice != null) cubit.choose(choice);
  tiles.forEach(cubit.place);
  await cubit.check();
}

/// Continues through the dialogue and the cards.
Future<void> skipToPractice(SessionCubit cubit) async {
  while (cubit.state.stage == SessionStage.dialogue || cubit.state.stage == SessionStage.cards) {
    await cubit.next();
  }
}

/// Answers everything right through to done.
Future<void> finishAll(SessionCubit cubit) async {
  await skipToPractice(cubit);
  while (cubit.state.stage == SessionStage.practice) {
    await answer(cubit, right: true);
    await cubit.next();
  }
}
