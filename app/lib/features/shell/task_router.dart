import 'package:flutter/widgets.dart';

import '../../core/navigation/bf_routes.dart';
import '../learning/screens/journey_screen.dart';
import '../learning/screens/smart_review_screen.dart';
import '../../core/constants/skills.dart';
import '../progress/data/progress_models.dart';
import '../pronunciation/screens/pronunciation_home_screen.dart';
import '../speaking/screens/speaking_home_screen.dart';
import '../writing/writing_start_screen.dart';
import 'shell_scope.dart';

/// One place that knows where each kind of task opens (plan items, quick practice, weaknesses).
void openTask(BuildContext context, TaskKind kind) {
  final shell = ShellScope.maybeOf(context);
  switch (kind) {
    case TaskKind.lesson:
    case TaskKind.quiz:
      if (shell != null) {
        shell.openTab(ShellScope.learn);
      } else {
        BfRoutes.push(context, const JourneyScreen());   // pushed screens (e.g. Skill detail) have no tab shell
      }
    case TaskKind.peers:
      shell?.openTab(ShellScope.peers);
    case TaskKind.review:
      BfRoutes.push(context, const SmartReviewScreen());
    case TaskKind.writing:
      BfRoutes.push(context, const WritingStartScreen());
    case TaskKind.speaking:
      BfRoutes.push(context, const SpeakingHomeScreen());
    case TaskKind.pronunciation:
      BfRoutes.push(context, const PronunciationHomeScreen());
  }
}

/// The practice that trains a skill best (skill detail, weak points).
TaskKind taskForSkill(Skill skill) => switch (skill) {
      Skill.vocabulary => TaskKind.review,
      Skill.grammar => TaskKind.lesson,
      Skill.writing => TaskKind.writing,
      Skill.speaking => TaskKind.speaking,
      Skill.pronunciation => TaskKind.pronunciation,
    };
