import '../../../core/constants/skills.dart';
import '../../../core/repositories.dart';
import 'progress_models.dart';

/// Learner progress, plan and motivation data. Screens only know THIS class.
/// Today it is served by [DemoProgressRepository]; a real API needs one ApiProgressRepository.
abstract class ProgressRepository {
  Future<LearnerOverview> overview();
  Future<void> setTaskDone(String taskId, bool done);
  Future<SkillDetail> skill(Skill skill);
  Future<List<Weakness>> weaknesses();
  Future<List<PlanTask>> weeklyPlan();
  Future<List<Achievement>> achievements();
  Future<List<Challenge>> challenges();
  Future<List<LeaderboardEntry>> leaderboard();
  Future<List<Certificate>> certificates();
  Future<List<ActivityItem>> activity();
}

/// One shared demo learner for the whole app run, created in [Repositories].
ProgressRepository progressRepository() => Repositories.progress();
