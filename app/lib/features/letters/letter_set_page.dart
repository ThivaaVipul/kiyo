import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:kiyo/core/audio/clip_player.dart';
import 'package:kiyo/core/content/content.dart';
import 'package:kiyo/core/feedback/feedback.dart';
import 'package:kiyo/core/progress/progress_store.dart';
import 'package:kiyo/features/lesson/cubit/session_cubit.dart';
import 'package:kiyo/features/lesson/widgets/session_view.dart';

/// A letter set session: a card per letter, practice, done. Needs the same dependencies as LessonPage above
/// it.
class LetterSetPage extends StatelessWidget {
  const LetterSetPage({super.key, required this.setId});

  final String setId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => SessionCubit.letters(
      setId: setId,
      content: context.read<ContentRepository>(),
      progress: context.read<ProgressStore>(),
      player: context.read<ClipPlayer>(),
      feedback: context.read<FeedbackPlayer>(),
    )..start(),
    child: const SessionView(),
  );
}
