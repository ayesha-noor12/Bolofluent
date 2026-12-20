import 'dart:math' as math;

import '../../../core/constants/cefr.dart';
import '../../../core/constants/skills.dart';
import 'placement_models.dart';

/// The placement scoring rules, as pure functions (easy to test and to explain).
class PlacementScoring {
  PlacementScoring._();

  /// MCQ band: climb A1 → C1. A band is passed when at least half of its questions are correct.
  /// The result is the highest band reached without a gap (never below A1).
  static String choiceBand(List<ChoiceQuestion> questions, Map<String, int> answers) {
    var reached = 0;                                      // index in cefrBands
    for (var i = 0; i < cefrBands.length; i++) {
      final atBand = questions.where((q) => q.band == cefrBands[i]).toList();
      if (atBand.isEmpty) continue;                       // no questions at this band → skip it
      final correct = atBand.where((q) => answers[q.id] == q.correctIndex).length;
      if (correct * 2 < atBand.length) break;             // less than half → stop climbing
      reached = i;
    }
    return cefrBands[reached];
  }

  /// Writing band (demo heuristic): too short → A1, otherwise by average sentence length.
  static String writingBand(String text, int minWords) {
    final words = countWords(text);
    if (words < minWords) return 'A1';
    final sentences = text.split(RegExp(r'[.!?]+')).where((s) => s.trim().isNotEmpty).length;
    final average = words / math.max(1, sentences);
    if (average < 8) return 'A2';
    if (average < 12) return 'B1';
    if (average < 16) return 'B2';
    return 'C1';
  }

  static int countWords(String text) =>
      RegExp(r"[A-Za-z0-9']+").allMatches(text).length;

  /// Whole result. Speaking/pronunciation are demo values until real speech scoring exists:
  /// speaking = average of vocabulary and grammar (rounded down) if every sentence was recorded,
  /// pronunciation = one band below speaking. Overall = the median of the five skills.
  static PlacementResult score(PlacementTest test, PlacementAnswers answers) {
    final vocabulary = choiceBand(test.vocabulary, answers.choices);
    final grammar = choiceBand(test.grammar, answers.choices);
    final writing = writingBand(answers.writing, test.writing.minWords);

    final allSpoken = test.speaking.every((s) => answers.spoken.contains(s.id));
    final speakingIndex = allSpoken ? (cefrIndex(vocabulary) + cefrIndex(grammar)) ~/ 2 : 0;
    final speaking = cefrBands[speakingIndex];
    final pronunciation = cefrBands[math.max(0, speakingIndex - 1)];

    final skillBands = {
      Skill.vocabulary: vocabulary,
      Skill.grammar: grammar,
      Skill.writing: writing,
      Skill.speaking: speaking,
      Skill.pronunciation: pronunciation,
    };
    final sorted = skillBands.values.map(cefrIndex).toList()..sort();
    return PlacementResult(
      overallBand: cefrBands[sorted[sorted.length ~/ 2]],   // median of 5
      skillBands: skillBands,
    );
  }
}
