import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:kiyo/app/motion.dart';
import 'package:kiyo/app/theme.dart';
import 'package:kiyo/core/audio/clip_player.dart';
import 'package:kiyo/features/lesson/cubit/session_cubit.dart';
import 'package:kiyo/features/lesson/practice/practice_view.dart';
import 'package:kiyo/features/lesson/widgets/card_view.dart';
import 'package:kiyo/features/lesson/widgets/cast.dart';
import 'package:kiyo/features/lesson/widgets/dialogue_view.dart';
import 'package:kiyo/features/lesson/widgets/done_view.dart';
import 'package:kiyo/features/lesson/widgets/lesson_kit.dart';
import 'package:kiyo/features/letters/widgets/letter_card.dart';
import 'package:kiyo/l10n/app_localizations.dart';
import 'package:kiyo/ui/whole_word_text.dart';

/// A session on screen, for the [SessionCubit] above it: the dialogue and the phrase cards (or a letter
/// set's letter cards) under the close button and progress bar, the practice (which has its own), then
/// the end. It follows the [ClipPlayer] so the speaker's mouth moves with the clip, and passes that down
/// as [SessionSpeech].
class SessionView extends StatefulWidget {
  const SessionView({super.key});

  @override
  State<SessionView> createState() => _SessionViewState();
}

class _SessionViewState extends State<SessionView> {
  late final ClipPlayer _player = context.read<ClipPlayer>();
  late final StreamSubscription<Duration> _positions;
  late final StreamSubscription<bool> _playing;
  Duration _position = Duration.zero;
  int _take = 0;

  /// The take the player said stopped; its speaker goes quiet.
  int? _stopped;

  @override
  void initState() {
    super.initState();
    _positions = _player.position.listen((position) => _position = position);
    _playing = _player.playing.listen(_onPlaying);
  }

  void _onPlaying(bool on) {
    final stopped = on ? null : _take;
    if (stopped != _stopped && mounted) setState(() => _stopped = stopped);
  }

  Duration _read() => _position;

  @override
  void dispose() {
    unawaited(_positions.cancel());
    unawaited(_playing.cancel());
    super.dispose();
  }

  /// Says why the session stopped asking Say questions, unless the learner chose to.
  void _speakingEnded(BuildContext context, SpeakEnd? end) {
    final l = AppLocalizations.of(context);
    final note = switch (end) {
      SpeakEnd.offline => l.practiceSayOffline,
      SpeakEnd.unavailable => l.practiceSayUnavailable,
      SpeakEnd.off => l.practiceSayOff,
      SpeakEnd.skipped || null => null,
    };
    if (note != null) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(note)));
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<SessionCubit, SessionState>(
      listenWhen: (before, now) => before.speakEnd != now.speakEnd,
      listener: (context, state) => _speakingEnded(context, state.speakEnd),
      child: _session(context),
    );
  }

  Widget _session(BuildContext context) {
    return BlocConsumer<SessionCubit, SessionState>(
      listenWhen: (before, now) => before.talk?.take != now.talk?.take,
      listener: (context, state) {
        if (state.talk case final talk?) {
          // A new clip starts from its beginning, wherever the last one got to.
          _take = talk.take;
          _position = Duration.zero;
        }
      },
      builder: (context, state) {
        final l = AppLocalizations.of(context);
        final talk = state.talk;
        final speech = talk == null || talk.take == _stopped
            ? null
            : Speech(speaker: talk.speaker, take: talk.take, mouth: talk.clip.mouth, position: _read);
        final body = switch (state.stage) {
          SessionStage.loading => const SizedBox.expand(),
          SessionStage.failed => _Message(text: l.lessonFailed),
          SessionStage.empty => _Message(text: l.reviewNothingDue),
          SessionStage.practice => const PracticeView(),
          SessionStage.done => DoneView(state: state),
          SessionStage.dialogue || SessionStage.cards => Column(
            children: [
              SessionTopBar(progress: state.progress),
              Expanded(
                child: state.stage == SessionStage.dialogue
                    ? DialogueView(state: state, speech: speech)
                    : state.letterSet != null
                    ? _LetterCards(state: state)
                    : CardView(state: state, speech: speech),
              ),
            ],
          ),
        };
        return Scaffold(
          backgroundColor: KiyoColors.of(context).page,
          body: SafeArea(
            bottom: false,
            child: ArtGate(
              scene: state.lesson?.scene,
              cast: {
                ...?state.lesson?.cast.keys,
                for (final question in state.exercises) question.speaker,
                ?state.host,
              },
              child: SessionSpeech(speech: speech, child: body),
            ),
          ),
        );
      },
    );
  }
}

/// A letter set's cards, one letter at a time with a word of the set that uses it, stepped through with
/// Continue and Back like the phrase cards.
class _LetterCards extends StatelessWidget {
  const _LetterCards({required this.state});

  final SessionState state;

  static const _padding = EdgeInsets.fromLTRB(KiyoShape.gutter, 6, KiyoShape.gutter, 8);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cubit = context.read<SessionCubit>();
    final still = MediaQuery.disableAnimationsOf(context);
    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, room) => SingleChildScrollView(
              padding: _padding,
              child: ConstrainedBox(
                // Centred while it fits; at large text it scrolls.
                constraints: BoxConstraints(minHeight: math.max(0, room.maxHeight - _padding.vertical)),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AnimatedSwitcher(
                      duration: still ? Duration.zero : Motion.blend,
                      switchInCurve: Motion.blendCurve,
                      // Only the new card fades in, as with the phrase cards.
                      layoutBuilder: (current, previous) => current ?? const SizedBox.shrink(),
                      child: LetterCard(
                        key: ValueKey(state.card),
                        letter: state.currentLetter,
                        example: state.currentExample,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        FootButton(label: l.lessonContinue, onPressed: cubit.next, onBack: state.canGoBack ? cubit.back : null),
      ],
    );
  }
}

/// A line for a session with nothing to show: no phrases due, or a lesson that wouldn't open.
class _Message extends StatelessWidget {
  const _Message({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      children: [
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(KiyoShape.gutter * 1.5),
              child: WholeWordText(text, style: Theme.of(context).textTheme.headlineSmall!),
            ),
          ),
        ),
        FootButton(label: l.lessonContinue, onPressed: () => leaveSession(context)),
      ],
    );
  }
}
