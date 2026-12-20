import '../../../core/constants/cefr.dart';
import '../../../core/constants/skills.dart';
import '../../setup/data/setup_options.dart';
import 'placement_models.dart';

/// One task of the first-week plan shown on "Your plan is ready".
class StarterTask {
  const StarterTask({required this.skill, required this.title, required this.minutes});

  final Skill skill;
  final String title;
  final int minutes;
}

/// The first plan, built from the placement result and the setup answers (pure, unit-tested).
/// Rule: the weakest skill comes first, the daily time is split across at most 3 tasks,
/// and the goal adds one goal-specific task.
class StarterPlan {
  const StarterPlan({required this.startBand, required this.focus, required this.daily, required this.minutes});

  final String startBand;
  final Skill focus;                  // weakest skill
  final List<StarterTask> daily;
  final int minutes;

  static StarterPlan build(PlacementResult result, {LearningGoal? goal, DailyTime? time}) {
    final minutes = (time ?? DailyTime.regular).minutes;
    final ranked = [...Skill.values]
      ..sort((a, b) => cefrIndex(result.skillBands[a] ?? 'A1')
          .compareTo(cefrIndex(result.skillBands[b] ?? 'A1')));
    final focus = ranked.first;

    final tasks = <StarterTask>[
      StarterTask(skill: Skill.vocabulary, title: 'One lesson on your journey', minutes: 0),
      StarterTask(skill: focus, title: _focusTitle(focus), minutes: 0),
      StarterTask(skill: _goalSkill(goal), title: _goalTitle(goal), minutes: 0),
    ];
    // Unique skills only, keep order.
    final seen = <String>{};
    final unique = tasks.where((t) => seen.add(t.title)).toList();
    final count = minutes <= 5 ? 2 : unique.length;
    final chosen = unique.take(count).toList();
    final share = minutes ~/ chosen.length;
    final rest = minutes - share * chosen.length;
    return StarterPlan(
      startBand: result.overallBand,
      focus: focus,
      minutes: minutes,
      daily: [
        for (var i = 0; i < chosen.length; i++)
          StarterTask(skill: chosen[i].skill, title: chosen[i].title, minutes: share + (i == 0 ? rest : 0)),
      ],
    );
  }

  static String _focusTitle(Skill skill) => switch (skill) {
        Skill.vocabulary => 'Review 10 new words',
        Skill.grammar => 'A short grammar drill',
        Skill.writing => 'Write a few sentences',
        Skill.speaking => 'Talk with the AI partner',
        Skill.pronunciation => 'Pronunciation coach drill',
      };

  static Skill _goalSkill(LearningGoal? goal) => switch (goal) {
        LearningGoal.exam => Skill.writing,
        LearningGoal.job => Skill.speaking,
        LearningGoal.study => Skill.writing,
        LearningGoal.travel => Skill.speaking,
        _ => Skill.speaking,
      };

  static String _goalTitle(LearningGoal? goal) => switch (goal) {
        LearningGoal.exam => 'Timed writing practice',
        LearningGoal.job => 'Interview role-play',
        LearningGoal.study => 'Write a short paragraph',
        LearningGoal.travel => 'Travel conversation',
        _ => 'Everyday chat practice',
      };
}
