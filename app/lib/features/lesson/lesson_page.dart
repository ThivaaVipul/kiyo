import 'package:flutter/material.dart';

/// A lesson session: dialogue, phrase cards, practice, done. Placeholder until the player lands.
class LessonPage extends StatelessWidget {
  const LessonPage({super.key, required this.lessonId});

  final String lessonId;

  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(), body: const SizedBox.shrink());
}
