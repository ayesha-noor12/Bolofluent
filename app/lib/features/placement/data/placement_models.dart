import '../../../core/constants/skills.dart';

/// The four parts of the placement test, in order.
enum PlacementSection {
  vocabulary('Vocabulary', 'Choose the word that fits best.', Skill.vocabulary),
  grammar('Grammar', 'Choose the correct form to complete each sentence.', Skill.grammar),
  writing('Writing', 'Write a short text in your own words.', Skill.writing),
  speaking('Speaking', 'Listen, then read each sentence aloud.', Skill.speaking);

  const PlacementSection(this.label, this.instruction, this.skill);

  final String label;
  final String instruction;
  final Skill skill;
}

/// A multiple-choice question (vocabulary or grammar) at one CEFR difficulty.
class ChoiceQuestion {
  const ChoiceQuestion({
    required this.id,
    required this.section,
    required this.band,
    required this.prompt,
    required this.options,
    required this.correctIndex,
  });

  final String id;
  final PlacementSection section;
  final String band;              // difficulty: A1 … C1
  final String prompt;
  final List<String> options;
  final int correctIndex;
}

/// The free-writing task.
class WritingPrompt {
  const WritingPrompt({required this.prompt, required this.minWords});
  final String prompt;
  final int minWords;
}

/// A sentence to read aloud.
class SpeakingSentence {
  const SpeakingSentence({required this.id, required this.band, required this.text});
  final String id;
  final String band;
  final String text;
}

/// The whole test as the repository delivers it.
class PlacementTest {
  const PlacementTest({
    required this.vocabulary,
    required this.grammar,
    required this.writing,
    required this.speaking,
    required this.waveform,
  });

  final List<ChoiceQuestion> vocabulary;
  final List<ChoiceQuestion> grammar;
  final WritingPrompt writing;
  final List<SpeakingSentence> speaking;

  /// Microphone levels (0..1) for the recording animation. Demo: a fixed sample;
  /// a real recorder will supply live levels later.
  final List<double> waveform;

  int get questionCount => vocabulary.length + grammar.length + 1 + speaking.length;
}

/// What the learner answered.
class PlacementAnswers {
  PlacementAnswers({Map<String, int>? choices, this.writing = '', Set<String>? spoken})
      : choices = choices ?? {},
        spoken = spoken ?? {};

  final Map<String, int> choices;      // question id → chosen option index
  String writing;
  final Set<String> spoken;            // ids of the sentences that were recorded
}

/// The placement outcome: one overall band and one band per skill.
class PlacementResult {
  const PlacementResult({required this.overallBand, required this.skillBands});

  final String overallBand;
  final Map<Skill, String> skillBands;
}
