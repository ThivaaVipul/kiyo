import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:kiyo/core/audio/clip_player.dart';
import 'package:kiyo/core/content/content.dart';
import 'package:kiyo/core/feedback/feedback.dart';
import 'package:kiyo/core/progress/progress_store.dart';
import 'package:kiyo/core/speech/speech_check.dart';
import 'package:kiyo/features/lesson/cubit/session_cubit.dart';
import 'package:kiyo/features/lesson/widgets/session_view.dart';

/// A lesson session: dialogue, phrase cards, practice, done. Needs the [ContentRepository],
/// [ProgressStore], [ClipPlayer], [FeedbackPlayer], [SpeechCheck] and MistakeReporter above it.
class LessonPage extends StatelessWidget {
  const LessonPage({super.key, required this.lessonId});

  final String lessonId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => SessionCubit.lesson(
      lessonId: lessonId,
      content: context.read<ContentRepository>(),
      progress: context.read<ProgressStore>(),
      player: context.read<ClipPlayer>(),
      feedback: context.read<FeedbackPlayer>(),
      speech: context.read<SpeechCheck>(),
    )..start(),
    child: const SessionView(),
  );
}
