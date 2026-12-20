/// How well one sound in a word was said.
enum SoundMark {
  good('Good'),
  close('Almost'),
  miss('Try again');

  const SoundMark(this.label);

  final String label;

  int get points => switch (this) {
        SoundMark.good => 100,
        SoundMark.close => 60,
        SoundMark.miss => 20,
      };
}

/// A sound the learner is training, e.g. /θ/ as in "think".
class PracticeSound {
  const PracticeSound({
    required this.id,
    required this.symbol,
    required this.name,
    required this.tip,
    required this.score,
    required this.previousScore,
  });

  final String id;
  final String symbol;          // IPA, e.g. /θ/
  final String name;            // e.g. "th as in think"
  final String tip;             // how to make the sound
  final int score;              // 0..100, latest
  final int previousScore;      // 0..100, a week ago

  int get change => score - previousScore;
  bool get isWeak => score < 70;
}

/// One part of a drill word. [focus] marks the letters of the sound being trained.
class WordPart {
  const WordPart(this.text, {this.focus = false});

  final String text;
  final bool focus;
}

class DrillWord {
  const DrillWord({required this.word, required this.ipa, required this.parts});

  final String word;
  final String ipa;
  final List<WordPart> parts;
}

class MarkedPart {
  const MarkedPart(this.text, this.mark, {this.focus = false});

  final String text;
  final SoundMark mark;
  final bool focus;
}

/// The result for one recorded word: every part gets a mark; the score is their average.
class WordResult {
  const WordResult({required this.word, required this.parts, this.hint});

  final String word;
  final List<MarkedPart> parts;
  final String? hint;

  int get score => parts.isEmpty
      ? 0
      : (parts.map((p) => p.mark.points).reduce((a, b) => a + b) / parts.length).round();

  bool get passed => score >= 80;
}

/// Summary after a drill: average of each word's best score.
class DrillSummary {
  DrillSummary({required this.sound, required Map<String, int> bestScores}) : bestScores = Map.unmodifiable(bestScores);

  final PracticeSound sound;
  final Map<String, int> bestScores;

  int get average => bestScores.isEmpty
      ? 0
      : (bestScores.values.reduce((a, b) => a + b) / bestScores.length).round();
}
