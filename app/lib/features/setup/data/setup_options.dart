import 'package:flutter/material.dart';

/// Why the learner is here (saved as profile "goal" = the enum name).
enum LearningGoal {
  exam('Exam preparation', 'IELTS, TOEFL and other English tests', Icons.workspace_premium_rounded),
  job('Job & interviews', 'Speak confidently at work and in interviews', Icons.work_rounded),
  study('Study / university', 'Follow lectures and write assignments', Icons.school_rounded),
  travel('Travel', 'Get around and talk to people abroad', Icons.flight_takeoff_rounded),
  conversation('Everyday conversation', 'Chat naturally about daily life', Icons.forum_rounded);

  const LearningGoal(this.title, this.subtitle, this.icon);

  final String title;
  final String subtitle;
  final IconData icon;

  static LearningGoal? fromName(Object? name) =>
      values.where((goal) => goal.name == name).firstOrNull;
}

/// Daily practice time (saved as profile "daily_minutes").
enum DailyTime {
  casual(5, 'Casual', Icons.local_cafe_rounded),
  regular(10, 'Regular', Icons.directions_walk_rounded),
  serious(15, 'Serious', Icons.directions_run_rounded),
  intense(20, 'Intense', Icons.bolt_rounded);

  const DailyTime(this.minutes, this.label, this.icon);

  final int minutes;
  final String label;
  final IconData icon;

  static DailyTime? fromMinutes(Object? minutes) =>
      values.where((time) => time.minutes == minutes).firstOrNull;
}
