import 'package:flutter/material.dart';

import '../../../core/constants/cefr.dart';
import '../../../core/constants/skills.dart';

/// One skill's current level: band (A1..C1) and a 0–100 score inside the whole scale.
class SkillScore {
  const SkillScore({required this.skill, required this.band, required this.score, required this.change});

  final Skill skill;
  final String band;
  final int score;          // 0..100 (used by the radar chart)
  final int change;         // points gained in the last 7 days
}

/// Folds 5 skill scores down to the 3 shown in every radar chart and skill list: grammar's
/// score counts toward Writing, pronunciation's toward Speaking (the lower band of the two,
/// the safer estimate; scores and weekly change averaged).
List<SkillScore> mergeToDisplaySkills(List<SkillScore> scores) {
  final byDisplay = <Skill, List<SkillScore>>{};
  for (final s in scores) {
    byDisplay.putIfAbsent(s.skill.displaySkill, () => []).add(s);
  }
  return [
    for (final skill in displaySkills)
      if (byDisplay[skill] case final group? when group.isNotEmpty)
        SkillScore(
          skill: skill,
          band: group.map((g) => g.band).reduce((a, b) => cefrIndex(a) <= cefrIndex(b) ? a : b),
          score: (group.map((g) => g.score).reduce((a, b) => a + b) / group.length).round(),
          change: (group.map((g) => g.change).reduce((a, b) => a + b) / group.length).round(),
        ),
  ];
}

/// Where a plan task opens.
enum TaskKind { lesson, review, writing, speaking, pronunciation, peers, quiz }

/// One item of today's adaptive plan (linked to a weakness when [reason] is set).
class PlanTask {
  const PlanTask({
    required this.id,
    required this.title,
    required this.kind,
    required this.skill,
    required this.minutes,
    this.reason,
    this.done = false,
  });

  final String id;
  final String title;
  final TaskKind kind;
  final Skill skill;
  final int minutes;
  final String? reason;      // "Because you mixed up past tenses"
  final bool done;

  PlanTask copyWith({bool? done}) => PlanTask(
      id: id, title: title, kind: kind, skill: skill, minutes: minutes, reason: reason, done: done ?? this.done);
}

/// Home dashboard summary.
class LearnerOverview {
  const LearnerOverview({
    required this.streakDays,
    required this.xp,
    required this.minutesToday,
    required this.week,
    required this.skills,
    required this.plan,
  });

  final int streakDays;
  final int xp;
  final int minutesToday;
  final List<bool> week;          // Mon..Sun: goal reached?
  final List<SkillScore> skills;
  final List<PlanTask> plan;
}

/// A recurring mistake with a real example (SRDS: explainable feedback).
class Weakness {
  const Weakness({
    required this.topic,
    required this.skill,
    required this.count,
    required this.wrong,
    required this.right,
    required this.tip,
  });

  final String topic;
  final Skill skill;
  final int count;          // times seen in the last 2 weeks
  final String wrong;
  final String right;
  final String tip;
}

class Achievement {
  const Achievement({
    required this.title,
    required this.description,
    required this.icon,
    required this.progress,
    required this.goal,
    this.xp = 0,
  });

  final String title;
  final String description;
  final IconData icon;
  final int progress;
  final int goal;
  final int xp;          // the XP reward for unlocking this badge

  bool get unlocked => progress >= goal;
}

class Challenge {
  const Challenge({required this.title, required this.description, required this.progress, required this.goal, required this.daysLeft, required this.xp});

  final String title;
  final String description;
  final int progress;
  final int goal;
  final int daysLeft;
  final int xp;
}

class LeaderboardEntry {
  const LeaderboardEntry({required this.rank, required this.name, required this.xp, this.isMe = false});

  final int rank;
  final String name;
  final int xp;
  final bool isMe;
}

class Certificate {
  const Certificate({required this.band, required this.earnedOn, required this.title});

  final String band;
  final DateTime earnedOn;
  final String title;
}

class ActivityItem {
  const ActivityItem({required this.title, required this.detail, required this.skill, required this.when, required this.xp});

  final String title;
  final String detail;
  final Skill skill;
  final DateTime when;
  final int xp;
}

/// One skill in detail: history points (weekly scores) and what to do next.
class SkillDetail {
  const SkillDetail({required this.score, required this.history, required this.strengths, required this.focus});

  final SkillScore score;
  final List<int> history;          // last 8 weeks, 0..100
  final List<String> strengths;
  final List<String> focus;
}
