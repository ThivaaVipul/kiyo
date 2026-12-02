import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:kiyo/core/audio/clip_player.dart';
import 'package:kiyo/core/content/content.dart';
import 'package:kiyo/core/feedback/feedback.dart';
import 'package:kiyo/core/progress/progress_store.dart';
import 'package:kiyo/features/lesson/cubit/session_cubit.dart';
import 'package:kiyo/features/lesson/widgets/session_view.dart';

/// A review session over the phrases that are due, then done. Needs the same dependencies as
/// LessonPage above it.
class ReviewPage extends StatelessWidget {
  const ReviewPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => SessionCubit.review(
      content: context.read<ContentRepository>(),
      progress: context.read<ProgressStore>(),
      player: context.read<ClipPlayer>(),
      feedback: context.read<FeedbackPlayer>(),
    )..start(),
    child: const SessionView(),
  );
}
