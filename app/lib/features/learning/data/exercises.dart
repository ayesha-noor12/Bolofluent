/// The 10 exercise templates of the lesson player, with PURE answer checking (unit-tested).
/// Every exercise knows its prompt, how to check an answer and how to show the right answer.
sealed class Exercise {
  const Exercise();

  /// Short instruction shown above the exercise ("Choose the meaning").
  String get instruction;

  /// The right answer as text, for the feedback sheet.
  String get solution;

  /// Whether [answer] is right. The type of [answer] depends on the template.
  bool check(Object? answer);

  /// Text normalisation for typed answers: case, spaces, curly quotes and end punctuation don't matter.
  static String normalise(String text) => text
      .toLowerCase()
      .replaceAll('’', "'")
      .replaceAll(RegExp(r'[.!?,;:"]'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  /// Number of single-letter edits between two words (Levenshtein), to forgive one small typo.
  static int editDistance(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;
    var previous = List<int>.generate(b.length + 1, (i) => i);
    for (var i = 1; i <= a.length; i++) {
      final current = [i, ...List.filled(b.length, 0)];
      for (var j = 1; j <= b.length; j++) {
        final cost = a[i - 1] == b[j - 1] ? 0 : 1;
        current[j] = [previous[j] + 1, current[j - 1] + 1, previous[j - 1] + cost].reduce((x, y) => x < y ? x : y);
      }
      previous = current;
    }
    return previous[b.length];
  }
}

/// A teaching card (word or grammar rule) shown before the exercises. Never graded.
class TeachCard extends Exercise {
  const TeachCard({required this.title, required this.body, this.example, this.audio});

  final String title;
  final String body;
  final String? example;
  final String? audio;

  @override
  String get instruction => 'New for you';
  @override
  String get solution => '';
  @override
  bool check(Object? answer) => true;
}

/// Pick one option. Used by: meaning, word, listen-and-choose, fill-the-gap, correct sentence.
enum ChoiceStyle { meaning, word, listen, gap, correctSentence }

class ChoiceExercise extends Exercise {
  const ChoiceExercise({
    required this.style,
    required this.prompt,
    required this.options,
    required this.answerIndex,
    this.audio,
  });

  final ChoiceStyle style;
  final String prompt;            // word, meaning, sentence with "____", or empty for listen
  final List<String> options;
  final int answerIndex;
  final String? audio;            // text to speak (listen style)

  @override
  String get instruction => switch (style) {
        ChoiceStyle.meaning => 'What does this word mean?',
        ChoiceStyle.word => 'Which word matches?',
        ChoiceStyle.listen => 'Listen and choose the word you hear',
        ChoiceStyle.gap => 'Fill in the gap',
        ChoiceStyle.correctSentence => 'Which sentence is correct?',
      };

  @override
  String get solution => options[answerIndex];

  /// Picture shown above the options (a 3D image named after the key): the target word, so the
  /// picture matches the word being learnt. None for listening (it would give the answer away)
  /// and for sentence exercises.
  String? get imageKey => switch (style) {
        ChoiceStyle.meaning => _key(prompt),
        ChoiceStyle.word => _key(solution),
        _ => null,
      };

  static String? _key(String word) {
    final key = word
        .toLowerCase()
        .replaceAll(RegExp(r"[^a-z0-9\s_-]"), '')
        .trim()
        .replaceAll(RegExp(r'[\s-]+'), '_');
    return key.isEmpty ? null : key;
  }

  @override
  bool check(Object? answer) => answer is int && answer == answerIndex;
}

/// Type the word that matches the meaning. One small typo is forgiven for words of 5+ letters.
class TypeWordExercise extends Exercise {
  const TypeWordExercise({required this.meaning, required this.word});

  final String meaning;
  final String word;

  @override
  String get instruction => 'Type the word';
  @override
  String get solution => word;

  @override
  bool check(Object? answer) {
    if (answer is! String) return false;
    final given = Exercise.normalise(answer);
    final right = Exercise.normalise(word);
    if (given == right) return true;
    return right.length >= 5 && Exercise.editDistance(given, right) <= 1;
  }

  /// True when the answer was accepted only thanks to the typo rule (the sheet says "Watch the spelling").
  bool isNearMiss(String answer) =>
      check(answer) && Exercise.normalise(answer) != Exercise.normalise(word);
}

/// Listen to a sentence and type it (dictation). Small differences in case/punctuation are ignored.
class DictationExercise extends Exercise {
  const DictationExercise({required this.sentence});

  final String sentence;

  @override
  String get instruction => 'Listen and type what you hear';
  @override
  String get solution => sentence;

  @override
  bool check(Object? answer) =>
      answer is String && Exercise.normalise(answer) == Exercise.normalise(sentence);
}

/// Match each word (left) with its meaning (right). Answer: map left index → right index.
class MatchPairsExercise extends Exercise {
  const MatchPairsExercise({required this.left, required this.right, required this.pairs});

  final List<String> left;
  final List<String> right;            // shuffled
  final Map<int, int> pairs;           // correct left → right

  @override
  String get instruction => 'Match the pairs';
  @override
  String get solution => [for (final e in pairs.entries) '${left[e.key]} = ${right[e.value]}'].join('\n');

  @override
  bool check(Object? answer) {
    if (answer is! Map<int, int> || answer.length != pairs.length) return false;
    return pairs.entries.every((e) => answer[e.key] == e.value);
  }
}

/// Put the words in the right order. Answer: the list of tiles in the chosen order.
class WordOrderExercise extends Exercise {
  const WordOrderExercise({required this.sentence, required this.tiles, this.translationHint});

  final String sentence;
  final List<String> tiles;            // shuffled words
  final String? translationHint;

  /// The sentence's words without end punctuation (what the tiles must spell).
  List<String> get target => Exercise.normalise(sentence).split(' ');

  @override
  String get instruction => 'Put the words in order';
  @override
  String get solution => sentence;

  @override
  bool check(Object? answer) {
    if (answer is! List<String>) return false;
    return Exercise.normalise(answer.join(' ')) == target.join(' ');
  }
}

/// Is the statement true? Answer: bool.
class TrueFalseExercise extends Exercise {
  const TrueFalseExercise({required this.statement, required this.isTrue, required this.explanation});

  final String statement;
  final bool isTrue;
  final String explanation;

  @override
  String get instruction => 'True or false?';
  @override
  String get solution => isTrue ? 'True. $explanation' : 'False. $explanation';

  @override
  bool check(Object? answer) => answer is bool && answer == isTrue;
}
