import 'package:flutter/material.dart';

import '../../../core/constants/skills.dart';
import '../../../core/demo_store.dart';
import 'progress_models.dart';
import 'progress_repository.dart';

/// Realistic demo learner: B1-ish, strongest in vocabulary, weakest in pronunciation.
/// Small delays make loading states visible, like a real network.
///
/// XP, streak, today's minutes and recent activity come from the shared [DemoStore], so they
/// grow as the learner finishes lessons, quizzes and writing checks.
class DemoProgressRepository implements ProgressRepository {
  /// Pass the app's shared store; tests get their own fresh one.
  DemoProgressRepository({this.delay = const Duration(milliseconds: 350), DateTime Function()? now, DemoStore? store})
      : _now = now ?? DateTime.now,
        store = store ?? DemoStore();

  final Duration delay;
  final DateTime Function() _now;
  final DemoStore store;

  final Set<String> _done = {'t1'};

  static const List<SkillScore> _skills = [
    SkillScore(skill: Skill.vocabulary, band: 'B1', score: 58, change: 4),
    SkillScore(skill: Skill.grammar, band: 'A2', score: 41, change: 2),
    SkillScore(skill: Skill.writing, band: 'B1', score: 52, change: 6),
    SkillScore(skill: Skill.speaking, band: 'A2', score: 39, change: 3),
    SkillScore(skill: Skill.pronunciation, band: 'A2', score: 33, change: 1),
  ];

  static const List<PlanTask> _plan = [
    PlanTask(id: 't1', title: 'Finish one lesson', kind: TaskKind.lesson, skill: Skill.vocabulary, minutes: 4),
    PlanTask(id: 't2', title: 'Review 8 words', kind: TaskKind.review, skill: Skill.vocabulary, minutes: 3,
        reason: '8 words are due for review today'),
    PlanTask(id: 't3', title: 'Practise the "th" sound', kind: TaskKind.pronunciation, skill: Skill.pronunciation,
        minutes: 3, reason: '"th" was your hardest sound this week'),
    PlanTask(id: 't4', title: 'Talk about your weekend', kind: TaskKind.speaking, skill: Skill.speaking, minutes: 5,
        reason: 'Past tense practice in conversation'),
  ];

  Future<T> _wait<T>(T value) async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    return value;
  }

  List<PlanTask> get _todayPlan => [for (final t in _plan) t.copyWith(done: _done.contains(t.id))];

  @override
  Future<LearnerOverview> overview() {
    final weekday = _now().weekday;               // 1 = Monday
    final minutes =
        _todayPlan.where((t) => t.done).fold<int>(0, (sum, t) => sum + t.minutes) + 3 + store.minutesToday;
    return _wait(LearnerOverview(
      streakDays: store.streakDays,
      xp: store.xp + _done.length * 15,
      minutesToday: minutes,
      week: [for (var day = 1; day <= 7; day++) (day < weekday && day != 2) || (day == weekday && store.practisedToday)],
      skills: _skills,
      plan: _todayPlan,
    ));
  }

  @override
  Future<void> setTaskDone(String taskId, bool done) async {
    done ? _done.add(taskId) : _done.remove(taskId);
    await _wait(null);
  }

  @override
  Future<SkillDetail> skill(Skill skill) {
    final score = _skills.firstWhere((s) => s.skill == skill);
    final history = [for (var i = 0; i < 8; i++) (score.score - 14 + i * 2).clamp(5, 100)];
    final (strengths, focus) = switch (skill) {
      Skill.vocabulary => (['Daily-life words', 'Food and travel'], ['Phrasal verbs', 'Work vocabulary']),
      Skill.grammar => (['Present simple', 'Articles a/an'], ['Past simple vs present perfect', 'Prepositions of time']),
      Skill.writing => (['Clear short sentences', 'Good spelling'], ['Linking words', 'Paragraph structure']),
      Skill.speaking => (['Greetings and small talk'], ['Speaking for 30+ seconds', 'Asking follow-up questions']),
      Skill.pronunciation => (['Long vowels'], ['"th" sounds', 'Word stress', 'Final -ed endings']),
    };
    return _wait(SkillDetail(score: score, history: history, strengths: strengths, focus: focus));
  }

  @override
  Future<List<Weakness>> weaknesses() => _wait(const [
        Weakness(topic: 'Past simple vs present perfect', skill: Skill.grammar, count: 7,
            wrong: 'I have seen him yesterday.', right: 'I saw him yesterday.',
            tip: 'With a finished time (yesterday, last week) use the past simple.'),
        Weakness(topic: 'The "th" sound', skill: Skill.pronunciation, count: 6,
            wrong: '"tree" for three', right: 'three /θriː/',
            tip: 'Put your tongue lightly between your teeth and blow air.'),
        Weakness(topic: 'Prepositions of time', skill: Skill.grammar, count: 4,
            wrong: 'See you in Monday.', right: 'See you on Monday.',
            tip: 'on + days, in + months and years, at + clock times.'),
        Weakness(topic: 'Linking ideas', skill: Skill.writing, count: 3,
            wrong: 'I was tired. I went to work.', right: 'I was tired, but I went to work.',
            tip: 'Join two ideas with and, but, because or so.'),
      ]);

  @override
  Future<List<PlanTask>> weeklyPlan() => _wait([
        ..._todayPlan,
        const PlanTask(id: 'w1', title: 'Write 80 words about a trip', kind: TaskKind.writing, skill: Skill.writing,
            minutes: 10, reason: 'Linking words practice'),
        const PlanTask(id: 'w2', title: 'Interview role-play with a peer', kind: TaskKind.peers, skill: Skill.speaking,
            minutes: 10, reason: 'Your goal: job & interviews'),
        const PlanTask(id: 'w3', title: 'Level quiz', kind: TaskKind.quiz, skill: Skill.grammar, minutes: 8),
      ]);

  @override
  Future<List<Achievement>> achievements() => _wait(const [
        Achievement(title: 'First steps', description: 'Finish your first lesson', icon: Icons.flag_rounded, progress: 1, goal: 1, xp: 20),
        Achievement(title: 'Week of water', description: 'Reach your daily goal 7 days in a row', icon: Icons.water_drop_rounded, progress: 6, goal: 7, xp: 50),
        Achievement(title: 'Word collector', description: 'Learn 100 words', icon: Icons.menu_book_rounded, progress: 64, goal: 100, xp: 40),
        Achievement(title: 'Clear writer', description: 'Score 80+ on a writing task', icon: Icons.edit_note_rounded, progress: 1, goal: 1, xp: 30),
        Achievement(title: 'Good listener', description: 'Finish 5 AI conversations', icon: Icons.forum_rounded, progress: 2, goal: 5, xp: 30),
        Achievement(title: 'Team player', description: 'Finish 3 peer sessions', icon: Icons.people_alt_rounded, progress: 0, goal: 3, xp: 25),
      ]);

  @override
  Future<List<Challenge>> challenges() => _wait(const [
        Challenge(title: 'Weekly river', description: 'Practise 60 minutes this week', progress: 38, goal: 60, daysLeft: 3, xp: 150),
        Challenge(title: 'Sound check', description: 'Do 5 pronunciation drills', progress: 2, goal: 5, daysLeft: 3, xp: 80),
        Challenge(title: 'Storyteller', description: 'Write 3 texts with 80+ words', progress: 1, goal: 3, daysLeft: 3, xp: 120),
      ]);

  @override
  Future<List<LeaderboardEntry>> leaderboard() => _wait([
        const LeaderboardEntry(rank: 1, name: 'Ayesha K.', xp: 1820),
        const LeaderboardEntry(rank: 2, name: 'Bilal R.', xp: 1610),
        const LeaderboardEntry(rank: 3, name: 'Sara M.', xp: 1395),
        // Same live total as the Progress screen's "Total XP" card, so XP always matches.
        LeaderboardEntry(rank: 4, name: 'You', xp: store.xp + _done.length * 15, isMe: true),
        const LeaderboardEntry(rank: 5, name: 'Hamza T.', xp: 1190),
        const LeaderboardEntry(rank: 6, name: 'Zainab A.', xp: 980),
        const LeaderboardEntry(rank: 7, name: 'Usman F.', xp: 870),
      ]);

  @override
  Future<List<Certificate>> certificates() => _wait([
        Certificate(band: 'A1', title: 'A1 Village complete', earnedOn: _now().subtract(const Duration(days: 40))),
        Certificate(band: 'A2', title: 'A2 Market Town complete', earnedOn: _now().subtract(const Duration(days: 9))),
      ]);

  @override
  Future<List<ActivityItem>> activity() {
    final now = _now();
    return _wait([
      for (final e in store.events)
        ActivityItem(title: e.title, detail: e.detail, skill: e.skill, when: e.when, xp: e.xp),
      ActivityItem(title: 'Lesson: Food and drink', detail: '3 new words', skill: Skill.vocabulary,
          when: now.subtract(const Duration(hours: 2)), xp: 15),
      ActivityItem(title: 'AI conversation: Ordering food', detail: 'Fluency 68 · 4 tips', skill: Skill.speaking,
          when: now.subtract(const Duration(hours: 20)), xp: 25),
      ActivityItem(title: 'Pronunciation drill: "th"', detail: '7 of 10 clear', skill: Skill.pronunciation,
          when: now.subtract(const Duration(days: 1, hours: 3)), xp: 10),
      ActivityItem(title: 'Writing: My last holiday', detail: 'Score 74 · 3 errors', skill: Skill.writing,
          when: now.subtract(const Duration(days: 2)), xp: 30),
      ActivityItem(title: 'Grammar: There is / there are', detail: 'Lesson complete', skill: Skill.grammar,
          when: now.subtract(const Duration(days: 3)), xp: 15),
    ]);
  }
}
