import 'package:flutter/material.dart';

import '../../../core/navigation/bf_routes.dart';
import '../../../core/widgets/widgets.dart';
import '../data/exercise_builder.dart';
import '../data/lesson_session.dart';
import '../learning_models.dart';
import '../learning_repository.dart';
import '../widgets/exercise_player.dart';
import 'lesson_complete_screen.dart';

/// Full-screen lesson player (REAL lesson content): teach cards, then exercises built from the lesson.
/// At the end the lesson is saved with the real API (completeLesson) and "Lesson complete"
/// shows XP and accuracy. Returns true when the lesson was completed.
class LessonPlayerScreen extends StatefulWidget {
  const LessonPlayerScreen({super.key, required this.lessonId, required this.repository});

  final int lessonId;
  final LearningRepository repository;

  @override
  State<LessonPlayerScreen> createState() => _LessonPlayerScreenState();
}

class _LessonPlayerScreenState extends State<LessonPlayerScreen> {
  late Future<LessonDetail> _future = widget.repository.lesson(widget.lessonId);
  bool _saving = false;

  void _retry() {
    final next = widget.repository.lesson(widget.lessonId);
    setState(() {
      _future = next;
    });
  }

  Future<void> _finish(LessonDetail lesson, LessonSession session) async {
    setState(() => _saving = true);
    try {
      final progress = await widget.repository.completeLesson(widget.lessonId);
      if (!mounted) return;
      await BfRoutes.fadeTo<bool>(
        context,
        LessonCompleteScreen(
          title: lesson.title,
          xp: session.xp,
          accuracy: session.accuracy,
          progress: progress,
          newWords: lesson.isGrammar ? 0 : lesson.words.length,
        ),
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      showBfSnackBar(context, friendlyError(error), onRetry: () => _finish(lesson, session));
    }
  }

  Future<void> _confirmLeave() async {
    final leave = await showBfConfirm(
      context,
      title: 'Leave this lesson?',
      message: 'Your answers in this lesson will not be saved.',
      confirmLabel: 'Leave lesson',
      cancelLabel: 'Keep learning',
      icon: Icons.logout_rounded,
    );
    if (leave && mounted) Navigator.of(context).pop(false);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: FutureBuilder<LessonDetail>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const BfSkeletonList(items: 3, itemHeight: 64);
              }
              if (snapshot.hasError) {
                return Column(children: [
                  BfHeaderBar(
                    leading: BfHeaderLeading.close,
                    onLeading: () => Navigator.of(context).pop(false),
                    safeTop: false,
                  ),
                  Expanded(child: BfErrorState(message: friendlyError(snapshot.error), onRetry: _retry)),
                ]);
              }
              final lesson = snapshot.data!;
              return ExercisePlayer(
                key: ValueKey(lesson.lessonId),
                steps: ExerciseBuilder(lesson).build(),
                finishing: _saving,
                onClose: _confirmLeave,
                onFinished: (session) => _finish(lesson, session),
              );
            },
          ),
        ),
      ),
    );
  }
}
