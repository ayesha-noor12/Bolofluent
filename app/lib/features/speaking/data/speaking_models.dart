import 'package:flutter/material.dart';

import '../../../core/constants/skills.dart';

class SpeakingScenario {
  const SpeakingScenario({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.band,
    required this.minutes,
    required this.turns,
  });

  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final String band;
  final int minutes;
  final int turns;          // learner turns before feedback
}

class ChatMessage {
  const ChatMessage({required this.fromAi, required this.text});

  final bool fromAi;
  final String text;
}

/// One explainable tip: what was said, a better way, and why (SRDS: explainable feedback).
class SpeakingTip {
  const SpeakingTip({required this.skill, required this.title, required this.said, required this.better, required this.why});

  final Skill skill;
  final String title;
  final String said;
  final String better;
  final String why;
}

class SpeakingFeedback {
  const SpeakingFeedback({
    required this.scores,
    required this.wordsPerMinute,
    required this.tips,
    required this.strength,
  });

  /// fluency, grammar, vocabulary, pronunciation → 0..100
  final Map<String, int> scores;
  final int wordsPerMinute;
  final List<SpeakingTip> tips;
  final String strength;

  int get overall => scores.isEmpty ? 0 : (scores.values.reduce((a, b) => a + b) / scores.length).round();
}

class SpeakingSessionSummary {
  const SpeakingSessionSummary({required this.title, required this.when, required this.overall, required this.minutes});

  final String title;
  final DateTime when;
  final int overall;
  final int minutes;
}
