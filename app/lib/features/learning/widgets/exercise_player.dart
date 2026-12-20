import 'package:flutter/material.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/widgets.dart';
import '../data/exercises.dart';
import '../data/lesson_session.dart';
import 'exercises/exercise_view.dart';
import 'feedback_panel.dart';

/// Runs a list of exercises: progress bar, one step at a time, Check → feedback → Continue.
/// Used by the lesson player and by smart review. Calls [onFinished] with the session at the end.
class ExercisePlayer extends StatefulWidget {
  const ExercisePlayer({
    super.key,
    required this.steps,
    required this.onFinished,
    required this.onClose,
    this.finishing = false,
  });

  final List<Exercise> steps;
  final ValueChanged<LessonSession> onFinished;
  final VoidCallback onClose;
  final bool finishing;         // saving at the end → button shows loading dots

  @override
  State<ExercisePlayer> createState() => _ExercisePlayerState();
}

class _ExercisePlayerState extends State<ExercisePlayer> {
  late final LessonSession _session = LessonSession(widget.steps);
  Object? _answer;
  bool? _lastCorrect;
  String? _note;

  void _check() {
    final step = _session.current;
    if (step is TeachCard) {
      _session.answer(null);
      _continue();
      return;
    }
    final answer = _answer;
    final correct = _session.answer(answer);
    setState(() {
      _lastCorrect = correct;
      _note = step is TypeWordExercise && answer is String && step.isNearMiss(answer)
          ? 'Almost! Watch the spelling: ${step.word}'
          : null;
    });
  }

  void _continue() {
    if (!_session.next()) {
      widget.onFinished(_session);
      return;
    }
    setState(() {
      _answer = null;
      _lastCorrect = null;
      _note = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final step = _session.current;
    final checked = _lastCorrect != null;
    final isTeach = step is TeachCard;
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.md, AppSpacing.screen, 0),
        child: Row(children: [
          BfBackButton(icon: Icons.close_rounded, onPressed: widget.onClose),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: BfProgressBar(
              value: _session.progress,
              semanticLabel: 'Step ${_session.index + 1} of ${_session.length}',
            ),
          ),
        ]),
      ),
      Expanded(
        child: AnimatedSwitcher(
          duration: AppMotion.base,
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween(begin: const Offset(0.08, 0), end: Offset.zero).animate(animation),
              child: child,
            ),
          ),
          child: SingleChildScrollView(
            key: ValueKey(_session.index),
            padding: const EdgeInsets.all(AppSpacing.screen),
            child: ExerciseView(
              exercise: step,
              checked: checked,
              onChanged: (value) => setState(() => _answer = value),
            ),
          ),
        ),
      ),
      AnimatedSwitcher(
        duration: AppMotion.base,
        transitionBuilder: (child, animation) => SizeTransition(sizeFactor: animation, axisAlignment: -1, child: child),
        child: checked
            ? FeedbackPanel(
                key: ValueKey('feedback-${_session.index}'),
                correct: _lastCorrect!,
                solution: step.solution,
                note: _note,
                onContinue: _continue,
              )
            : Padding(
                key: ValueKey('check-${_session.index}'),
                padding: EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xs, AppSpacing.screen,
                    AppSpacing.md + MediaQuery.viewPaddingOf(context).bottom),
                child: BfPillButton(
                  label: isTeach ? 'Got it' : 'Check',
                  loading: widget.finishing,
                  onPressed: isTeach || _answer != null ? _check : null,
                ),
              ),
      ),
    ]);
  }
}
