import 'package:flutter/material.dart';

import '../../../core/repositories.dart';
import 'peer_models.dart';

/// Peer practice data. The real version will use a matching queue and a moderated
/// real-time channel; this demo plays a scripted partner so the full flow can be shown.
abstract class PeerRepository {
  Future<bool> safetyAccepted();
  Future<void> acceptSafety();
  Future<List<PeerScenario>> scenarios();

  /// Returns null when no partner is online for these preferences (cold start).
  Future<PeerMatch?> findMatch(PeerPreferences preferences);

  /// The partner's first message when the chat opens.
  Future<String> opening(PeerMatch match);

  /// The partner's next message, or null when the partner has nothing more to say.
  Future<String?> partnerReply(PeerMatch match, int turn, String myText);
  Future<PeerSkillReport> skillReport(PeerSessionStats stats);
  Future<void> rate(String sessionId, int stars, Set<String> tags);
  Future<void> reportUser(PeerUser user, ReportReason reason, String details);
  Future<void> block(PeerUser user);
  Future<void> unblock(String userId);
  Future<List<PeerUser>> blocked();
  Future<List<PeerHistoryItem>> history();
}

class DemoPeerRepository implements PeerRepository {
  DemoPeerRepository({this.delay = const Duration(milliseconds: 600), this.matchDelay = const Duration(milliseconds: 2400), DateTime? now})
      : _now = now;

  final Duration delay;
  final Duration matchDelay;
  final DateTime? _now;
  bool _safety = false;
  final List<PeerUser> _blocked = [];
  final List<PeerHistoryItem> _history = [];
  int _sessions = 0;

  DateTime get now => _now ?? DateTime.now();

  static const scenarioList = [
    PeerScenario(
      id: 'interview',
      title: 'Job interview',
      description: 'One person interviews, the other answers about skills and plans.',
      icon: Icons.work_outline_rounded,
      roles: ['Candidate', 'Interviewer'],
      band: 'B1',
      prompts: ['Introduce yourself in two sentences.', 'Talk about a problem you solved.', 'Ask one question about the job.'],
    ),
    PeerScenario(
      id: 'cafe',
      title: 'At the café',
      description: 'Order food and drinks, ask about the menu, pay the bill.',
      icon: Icons.local_cafe_outlined,
      roles: ['Customer', 'Waiter'],
      band: 'A2',
      prompts: ['Greet and ask for a table.', 'Ask what they recommend.', 'Ask for the bill politely.'],
    ),
    PeerScenario(
      id: 'class',
      title: 'Class presentation',
      description: 'Present a short idea and answer your classmate’s questions.',
      icon: Icons.co_present_outlined,
      roles: ['Presenter', 'Classmate'],
      band: 'B1',
      prompts: ['Say your topic and why it matters.', 'Give one example.', 'Answer a question clearly.'],
    ),
    PeerScenario(
      id: 'travel',
      title: 'Travel plans',
      description: 'Plan a weekend trip together: where, how and how much.',
      icon: Icons.luggage_outlined,
      roles: ['Planner', 'Friend'],
      band: 'A2',
      prompts: ['Suggest a place to visit.', 'Agree on transport.', 'Decide the budget.'],
    ),
  ];

  static const _partners = [
    PeerUser(id: 'p1', name: 'Sara Malik', band: 'B1', city: 'Lahore', rating: 4.8, sessions: 23),
    PeerUser(id: 'p2', name: 'Ahmed Raza', band: 'B1', city: 'Karachi', rating: 4.6, sessions: 15),
    PeerUser(id: 'p3', name: 'Hina Shah', band: 'A2', city: 'Islamabad', rating: 4.9, sessions: 31),
  ];

  static const _lines = <String, List<String>>{
    'interview': [
      'Good morning! Thanks for coming. Could you tell me a little about yourself?',
      'That sounds great. Can you tell me about a problem you solved at work or university?',
      'Interesting! Why do you want to join our company?',
      'Thank you. Do you have any questions for me?',
    ],
    'cafe': [
      'Hello and welcome! A table for one?',
      'Here is the menu. Our chicken sandwich is very popular today.',
      'Sure. Would you like something to drink with that?',
      'Of course. That is 950 rupees, please.',
    ],
    'class': [
      'Hi! What is your presentation about?',
      'Why did you choose this topic?',
      'Can you give us an example?',
      'Thanks, that was clear. How can students use this idea?',
    ],
    'travel': [
      'I am so ready for a break! Where should we go this weekend?',
      'Nice idea. How should we get there, by bus or by train?',
      'Okay. How much money do you want to spend?',
      'Perfect, let’s book it tonight!',
    ],
  };

  @override
  Future<String> opening(PeerMatch match) async {
    await Future<void>.delayed(delay);
    return _lines[match.preferences.scenario.id]!.first;
  }

  @override
  Future<bool> safetyAccepted() async => _safety;

  @override
  Future<void> acceptSafety() async {
    await Future<void>.delayed(delay ~/ 3);
    _safety = true;
  }

  @override
  Future<List<PeerScenario>> scenarios() async {
    await Future<void>.delayed(delay);
    return scenarioList;
  }

  @override
  Future<PeerMatch?> findMatch(PeerPreferences preferences) async {
    await Future<void>.delayed(matchDelay);
    // Demo cold start: nobody one level up is online right now.
    if (preferences.level == PartnerLevel.higher) return null;
    final available = _partners.where((p) => !_blocked.any((b) => b.id == p.id)).toList();
    if (available.isEmpty) return null;
    final partner = available[_sessions % available.length];
    _sessions++;
    return PeerMatch(
      sessionId: 'demo-$_sessions',
      partner: partner,
      preferences: preferences,
      sharedGoal: 'Both of you want to sound confident in ${preferences.scenario.title.toLowerCase()}s.',
    );
  }

  @override
  Future<String?> partnerReply(PeerMatch match, int turn, String myText) async {
    await Future<void>.delayed(delay * 2);
    final lines = _lines[match.preferences.scenario.id]!;
    final next = turn + 1;
    return next < lines.length ? lines[next] : null;
  }

  @override
  Future<PeerSkillReport> skillReport(PeerSessionStats stats) async {
    await Future<void>.delayed(delay * 2);
    final effort = (stats.myWords / 4).clamp(0, 12).round();
    final report = PeerSkillReport(
      scores: {
        'Fluency': 64 + effort,
        'Grammar': 60 + effort ~/ 2,
        'Vocabulary': 70 + effort ~/ 2,
        'Interaction': 72 + effort,
        'Confidence': 66 + effort,
      },
      highlight: 'You answered every question and kept the talk moving.',
      tips: const [
        PeerTip(said: 'I am working here since two years.', better: 'I have worked here for two years.',
            why: 'Use the present perfect with "for" to talk about time up to now.'),
        PeerTip(said: 'Give me the bill.', better: 'Could I have the bill, please?',
            why: '"Could I have…" sounds polite in shops and cafés.'),
        PeerTip(said: 'It was very very good.', better: 'It was excellent.',
            why: 'One strong word sounds more natural than repeating "very".'),
      ],
    );
    _history.insert(
      0,
      PeerHistoryItem(
        partnerName: stats.match.partner.name,
        scenarioTitle: stats.match.preferences.scenario.title,
        when: now,
        minutes: stats.duration.inMinutes.clamp(1, 60),
        overall: report.overall,
      ),
    );
    return report;
  }

  @override
  Future<void> rate(String sessionId, int stars, Set<String> tags) => Future<void>.delayed(delay);

  @override
  Future<void> reportUser(PeerUser user, ReportReason reason, String details) => Future<void>.delayed(delay);

  @override
  Future<void> block(PeerUser user) async {
    await Future<void>.delayed(delay ~/ 2);
    if (!_blocked.any((b) => b.id == user.id)) _blocked.add(user);
  }

  @override
  Future<void> unblock(String userId) async {
    await Future<void>.delayed(delay ~/ 2);
    _blocked.removeWhere((b) => b.id == userId);
  }

  @override
  Future<List<PeerUser>> blocked() async {
    await Future<void>.delayed(delay ~/ 2);
    return List.unmodifiable(_blocked);
  }

  @override
  Future<List<PeerHistoryItem>> history() async {
    await Future<void>.delayed(delay);
    return [
      ..._history,
      PeerHistoryItem(partnerName: 'Ahmed Raza', scenarioTitle: 'At the café', when: now.subtract(const Duration(days: 2)), minutes: 9, overall: 71),
      PeerHistoryItem(partnerName: 'Hina Shah', scenarioTitle: 'Travel plans', when: now.subtract(const Duration(days: 6)), minutes: 12, overall: 68),
    ];
  }
}

/// The app's peers repository (chosen in [Repositories]; no backend API → demo).
PeerRepository peerRepository() => Repositories.peers();
