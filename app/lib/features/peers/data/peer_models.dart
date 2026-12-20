import 'package:flutter/material.dart';

/// A role-play situation two learners act out.
class PeerScenario {
  const PeerScenario({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.roles,
    required this.prompts,
    required this.band,
  });

  final String id;
  final String title;
  final String description;
  final IconData icon;
  final List<String> roles;       // [my role, partner role]
  final List<String> prompts;     // conversation cards shown in the chat room
  final String band;
}

enum PartnerLevel {
  same('My level'),
  higher('One level up'),
  any('Any level');

  const PartnerLevel(this.label);

  final String label;
}

class PeerPreferences {
  const PeerPreferences({required this.scenario, this.level = PartnerLevel.same, this.minutes = 10, this.myRoleIndex = 0});

  final PeerScenario scenario;
  final PartnerLevel level;
  final int minutes;
  final int myRoleIndex;

  String get myRole => scenario.roles[myRoleIndex];
  String get partnerRole => scenario.roles[1 - myRoleIndex];

  PeerPreferences copyWith({PartnerLevel? level, int? minutes, int? myRoleIndex}) => PeerPreferences(
        scenario: scenario,
        level: level ?? this.level,
        minutes: minutes ?? this.minutes,
        myRoleIndex: myRoleIndex ?? this.myRoleIndex,
      );
}

class PeerUser {
  const PeerUser({required this.id, required this.name, required this.band, required this.city, required this.rating, required this.sessions});

  final String id;
  final String name;
  final String band;
  final String city;
  final double rating;     // 0..5
  final int sessions;
}

class PeerMatch {
  const PeerMatch({required this.sessionId, required this.partner, required this.preferences, required this.sharedGoal});

  final String sessionId;
  final PeerUser partner;
  final PeerPreferences preferences;
  final String sharedGoal;
}

class PeerMessage {
  const PeerMessage({required this.fromMe, required this.text});

  final bool fromMe;
  final String text;
}

/// What happened in a finished session (shown on the end screen).
class PeerSessionStats {
  const PeerSessionStats({required this.match, required this.duration, required this.myMessages, required this.myWords});

  final PeerMatch match;
  final Duration duration;
  final int myMessages;
  final int myWords;

  /// Counts the words the learner wrote in [messages].
  static PeerSessionStats from(PeerMatch match, Duration duration, List<PeerMessage> messages) {
    final mine = messages.where((m) => m.fromMe).toList();
    final words = mine.fold<int>(0, (sum, m) => sum + m.text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length);
    return PeerSessionStats(match: match, duration: duration, myMessages: mine.length, myWords: words);
  }
}

/// One better-way suggestion from the session.
class PeerTip {
  const PeerTip({required this.said, required this.better, required this.why});

  final String said;
  final String better;
  final String why;
}

/// The 5-skill report after a peer session.
class PeerSkillReport {
  const PeerSkillReport({required this.scores, required this.tips, required this.highlight});

  /// Fluency, Grammar, Vocabulary, Interaction, Confidence → 0..100.
  final Map<String, int> scores;
  final List<PeerTip> tips;
  final String highlight;

  int get overall => scores.isEmpty ? 0 : (scores.values.reduce((a, b) => a + b) / scores.length).round();

  String get strongest => scores.entries.reduce((a, b) => b.value > a.value ? b : a).key;
  String get weakest => scores.entries.reduce((a, b) => b.value < a.value ? b : a).key;
}

enum ReportReason {
  rude('Rude or offensive'),
  harassment('Harassment or bullying'),
  personal('Asked for personal details'),
  inappropriate('Sexual or inappropriate content'),
  spam('Spam or advertising'),
  other('Something else');

  const ReportReason(this.label);

  final String label;
}

class PeerHistoryItem {
  const PeerHistoryItem({required this.partnerName, required this.scenarioTitle, required this.when, required this.minutes, required this.overall});

  final String partnerName;
  final String scenarioTitle;
  final DateTime when;
  final int minutes;
  final int overall;
}
