import 'package:flutter/material.dart';

import '../../../core/constants/skills.dart';
import '../../../core/repositories.dart';
import 'speaking_models.dart';

/// AI speaking partner. Today: [DemoSpeakingRepository] with scripted, realistic conversations
/// (no audio package yet: "recording" returns a prepared transcript). A real API = one new class.
abstract class SpeakingRepository {
  Future<List<SpeakingScenario>> scenarios();
  Future<String> opening(String scenarioId);
  /// What the speech recogniser "heard" for the learner's turn [turn] (0-based).
  Future<String> transcribe(String scenarioId, int turn);
  /// The AI's answer to the learner, or null when the conversation is complete.
  Future<String?> reply(String scenarioId, int turn, String learnerText);
  Future<SpeakingFeedback> feedback(String scenarioId, List<String> learnerTurns);
  Future<List<SpeakingSessionSummary>> history();
}

class DemoSpeakingRepository implements SpeakingRepository {
  DemoSpeakingRepository({this.delay = const Duration(milliseconds: 700), DateTime Function()? now})
      : _now = now ?? DateTime.now;

  final Duration delay;
  final DateTime Function() _now;
  final List<SpeakingSessionSummary> _history = [];

  static const List<SpeakingScenario> _scenarios = [
    SpeakingScenario(id: 'food', title: 'Ordering food', subtitle: 'At a café with a friendly waiter',
        icon: Icons.local_cafe_rounded, band: 'A2', minutes: 4, turns: 3),
    SpeakingScenario(id: 'weekend', title: 'Your weekend', subtitle: 'Small talk with a colleague',
        icon: Icons.weekend_rounded, band: 'A2', minutes: 5, turns: 3),
    SpeakingScenario(id: 'interview', title: 'Job interview', subtitle: 'Tell me about yourself',
        icon: Icons.work_rounded, band: 'B1', minutes: 6, turns: 3),
    SpeakingScenario(id: 'directions', title: 'Asking the way', subtitle: 'Find the train station',
        icon: Icons.signpost_rounded, band: 'A1', minutes: 3, turns: 3),
  ];

  static const Map<String, List<String>> _ai = {
    'food': [
      'Hi there! Welcome to River Café. What would you like to order today?',
      'Good choice. Would you like something to drink with that?',
      'Perfect. Is that for here or to take away?',
      'Lovely, that will be eight dollars. Enjoy your meal!',
    ],
    'weekend': [
      'Morning! How was your weekend?',
      'That sounds nice. What did you do on Sunday?',
      'Oh, I love that. Do you do that often?',
      'Great! Let’s grab a coffee and talk more later.',
    ],
    'interview': [
      'Thanks for coming in. Could you tell me a little about yourself?',
      'Interesting. Why do you want to work with us?',
      'What would you say is your biggest strength?',
      'Thank you, that was very helpful. We will be in touch soon.',
    ],
    'directions': [
      'Hello! You look a bit lost. Can I help you?',
      'Sure. Go straight and turn left at the bank. Do you have a map?',
      'No problem. It takes about ten minutes on foot.',
      'You’re welcome. Have a good trip!',
    ],
  };

  static const Map<String, List<String>> _learner = {
    'food': [
      'Hello, I would like a chicken sandwich please',
      'Yes, I want a orange juice please',
      'For here, thank you',
    ],
    'weekend': [
      'It was very good, I go to my uncle house on Saturday',
      'On Sunday I played cricket with my friends in the park',
      'Yes, we play every week when the weather is nice',
    ],
    'interview': [
      'My name is Ali and I am studying computer science, I like to build apps',
      'Because your company make useful products and I want to learn from experts',
      'I think my biggest strength is I am very hard working and patient',
    ],
    'directions': [
      'Yes please, where is the train station',
      'No, I do not have a map',
      'Thank you very much for your help',
    ],
  };

  Future<T> _wait<T>(T value) async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    return value;
  }

  @override
  Future<List<SpeakingScenario>> scenarios() => _wait(_scenarios);

  @override
  Future<String> opening(String scenarioId) => _wait(_ai[scenarioId]!.first);

  @override
  Future<String> transcribe(String scenarioId, int turn) {
    final lines = _learner[scenarioId]!;
    return _wait(lines[turn.clamp(0, lines.length - 1)]);
  }

  @override
  Future<String?> reply(String scenarioId, int turn, String learnerText) {
    final lines = _ai[scenarioId]!;
    final next = turn + 1;
    return _wait(next < lines.length ? lines[next] : null);
  }

  @override
  Future<SpeakingFeedback> feedback(String scenarioId, List<String> learnerTurns) {
    final scenario = _scenarios.firstWhere((s) => s.id == scenarioId);
    final words = learnerTurns.fold<int>(0, (sum, t) => sum + t.split(' ').length);
    final result = SpeakingFeedback(
      scores: {'Fluency': 68, 'Grammar': 61, 'Vocabulary': 72, 'Pronunciation': 64},
      wordsPerMinute: (words * 60 / (learnerTurns.length * 8)).round().clamp(40, 160),
      strength: 'You answered every question clearly and kept the conversation going.',
      tips: const [
        SpeakingTip(skill: Skill.grammar, title: 'a / an before vowel sounds',
            said: 'I want a orange juice', better: 'I’d like an orange juice',
            why: 'Use "an" before a vowel sound. "I’d like" is also more polite than "I want".'),
        SpeakingTip(skill: Skill.grammar, title: 'Past tense for finished time',
            said: 'I go to my uncle house on Saturday', better: 'I went to my uncle’s house on Saturday',
            why: 'Saturday is finished, so use the past: went. Add ’s to show the house belongs to him.'),
        SpeakingTip(skill: Skill.pronunciation, title: 'The "th" in "thank"',
            said: '"tank you"', better: '"thank you" /θæŋk/',
            why: 'Put your tongue lightly between your teeth and blow air for /θ/.'),
        SpeakingTip(skill: Skill.vocabulary, title: 'A more natural phrase',
            said: 'I am very hard working', better: 'I’m hard-working and reliable',
            why: 'Two adjectives together sound confident and natural in interviews.'),
      ],
    );
    _history.insert(0, SpeakingSessionSummary(title: scenario.title, when: _now(), overall: result.overall, minutes: scenario.minutes));
    return _wait(result);
  }

  @override
  Future<List<SpeakingSessionSummary>> history() {
    final now = _now();
    return _wait([
      ..._history,
      SpeakingSessionSummary(title: 'Ordering food', when: now.subtract(const Duration(days: 1)), overall: 66, minutes: 4),
      SpeakingSessionSummary(title: 'Asking the way', when: now.subtract(const Duration(days: 4)), overall: 59, minutes: 3),
    ]);
  }
}

/// The app's speaking repository (chosen in [Repositories]; no backend API → demo).
SpeakingRepository speakingRepository() => Repositories.speaking();
