import 'dart:math' as math;

import '../learning_models.dart';
import 'exercises.dart';

/// Builds the lesson player's steps from a REAL lesson (its words or grammar point).
/// Shuffling uses the lesson id as the seed, so the same lesson always gives the same order.
class ExerciseBuilder {
  ExerciseBuilder(this.lesson) : _random = math.Random(lesson.lessonId);

  final LessonDetail lesson;
  final math.Random _random;

  /// Extra wrong options when a lesson has too few words of its own.
  static const List<String> _spareWords = ['window', 'happy', 'quickly', 'garden', 'river', 'yellow'];
  static const List<String> _spareMeanings = [
    'a place where you keep books',
    'very fast',
    'the colour of the sun',
    'a small animal that says meow',
  ];

  /// Words that grammar exercises swap to make a wrong sentence.
  static const List<List<String>> swapGroups = [
    ['am', 'is', 'are'],
    ['was', 'were'],
    ['a', 'an'],
    ['in', 'on', 'at'],
    ['has', 'have'],
    ['do', 'does'],
  ];

  List<Exercise> build() => lesson.isGrammar ? _grammar() : _vocabulary();

  // ---------------- Vocabulary ----------------

  List<Exercise> _vocabulary() {
    final words = lesson.words;
    if (words.isEmpty) return const [];
    String w(int i) => words[i % words.length]['word'] as String;
    String m(int i) => words[i % words.length]['meaning'] as String;
    String e(int i) => words[i % words.length]['example'] as String;

    final steps = <Exercise>[
      for (var i = 0; i < words.length; i++) TeachCard(title: w(i), body: m(i), example: e(i), audio: w(i)),
      _choice(ChoiceStyle.meaning, w(0), m(0), [for (var i = 0; i < words.length; i++) m(i), ..._spareMeanings]),
      _choice(ChoiceStyle.listen, '', w(1), [for (var i = 0; i < words.length; i++) w(i), ..._spareWords], audio: w(1)),
      _gap(e(2), w(2), [for (var i = 0; i < words.length; i++) w(i), ..._spareWords]),
      TypeWordExercise(meaning: m(0), word: w(0)),
      _choice(ChoiceStyle.word, m(1), w(1), [for (var i = 0; i < words.length; i++) w(i), ..._spareWords]),
      if (words.length >= 2) _match(words),
      _trueFalse(w(2), m(2), m(1)),
      _order(e(0)),
      DictationExercise(sentence: e(1)),
    ];
    return steps;
  }

  // ---------------- Grammar ----------------

  List<Exercise> _grammar() {
    final examples = lesson.examples;
    final steps = <Exercise>[
      TeachCard(title: lesson.title, body: lesson.explanation, example: examples.join('\n')),
    ];
    for (var i = 0; i < examples.length; i++) {
      final sentence = examples[i];
      final wrong = corrupt(sentence);
      if (wrong != null) {
        steps.add(i.isEven
            ? _correctSentence(sentence, wrong)
            : TrueFalseExercise(
                statement: wrong,
                isTrue: false,
                explanation: 'The correct sentence is: $sentence',
              ));
        final gapWord = _swapWordIn(sentence);
        if (gapWord != null) {
          final group = swapGroups.firstWhere((g) => g.contains(gapWord.toLowerCase()));
          steps.add(_gap(sentence, gapWord, group));
        }
      }
      steps.add(_order(sentence));
    }
    if (examples.isNotEmpty) steps.add(DictationExercise(sentence: examples.last));
    return steps;
  }

  // ---------------- Helpers (public ones are unit-tested) ----------------

  /// The first word of [sentence] that belongs to a swap group, or null.
  static String? _swapWordIn(String sentence) {
    for (final token in sentence.split(' ')) {
      final clean = token.replaceAll(RegExp(r'[^A-Za-z]'), '').toLowerCase();
      if (swapGroups.any((g) => g.contains(clean))) return token.replaceAll(RegExp(r'[^A-Za-z]'), '');
    }
    return null;
  }

  /// A grammatically wrong copy of [sentence]: one swap-group word replaced by another one.
  /// Null when the sentence has no such word.
  static String? corrupt(String sentence) {
    final tokens = sentence.split(' ');
    for (var i = 0; i < tokens.length; i++) {
      final clean = tokens[i].replaceAll(RegExp(r'[^A-Za-z]'), '');
      final lower = clean.toLowerCase();
      for (final group in swapGroups) {
        if (!group.contains(lower)) continue;
        final other = group[(group.indexOf(lower) + 1) % group.length];
        final replaced = clean[0] == clean[0].toUpperCase() ? other[0].toUpperCase() + other.substring(1) : other;
        tokens[i] = tokens[i].replaceFirst(clean, replaced);
        return tokens.join(' ');
      }
    }
    return null;
  }

  List<String> _options(String right, Iterable<String> pool, {int count = 4}) {
    final others = pool.where((o) => o != right).toSet().toList()..shuffle(_random);
    return [right, ...others.take(count - 1)]..shuffle(_random);
  }

  ChoiceExercise _choice(ChoiceStyle style, String prompt, String right, Iterable<String> pool, {String? audio}) {
    final options = _options(right, pool);
    return ChoiceExercise(style: style, prompt: prompt, options: options, answerIndex: options.indexOf(right), audio: audio);
  }

  ChoiceExercise _gap(String sentence, String word, Iterable<String> pool) {
    if (!RegExp('\\b${RegExp.escape(word)}\\b', caseSensitive: false).hasMatch(sentence)) {
      return _choice(ChoiceStyle.word, sentence, word, pool);      // word not in the example: ask it directly
    }
    final gapped = sentence.replaceFirst(RegExp('\\b${RegExp.escape(word)}\\b', caseSensitive: false), '____');
    final options = _options(word.toLowerCase(), pool.map((p) => p.toLowerCase()), count: math.min(4, pool.length + 1));
    return ChoiceExercise(style: ChoiceStyle.gap, prompt: gapped, options: options,
        answerIndex: options.indexOf(word.toLowerCase()), audio: sentence);
  }

  ChoiceExercise _correctSentence(String right, String wrong) {
    final options = [right, wrong]..shuffle(_random);
    return ChoiceExercise(style: ChoiceStyle.correctSentence, prompt: '', options: options,
        answerIndex: options.indexOf(right));
  }

  MatchPairsExercise _match(List<Map<String, dynamic>> words) {
    final take = words.take(4).toList();
    final left = [for (final w in take) w['word'] as String];
    final meanings = [for (final w in take) w['meaning'] as String];
    final right = [...meanings]..shuffle(_random);
    return MatchPairsExercise(
      left: left,
      right: right,
      pairs: {for (var i = 0; i < left.length; i++) i: right.indexOf(meanings[i])},
    );
  }

  TrueFalseExercise _trueFalse(String word, String meaning, String otherMeaning) {
    final truthful = _random.nextBool() || otherMeaning == meaning;
    return TrueFalseExercise(
      statement: '"$word" means "${truthful ? meaning : otherMeaning}".',
      isTrue: truthful,
      explanation: '"$word" means "$meaning".',
    );
  }

  WordOrderExercise _order(String sentence) {
    final tiles = sentence.trim().replaceAll(RegExp(r'[.!?]+$'), '').split(RegExp(r'\s+'));
    final shuffled = [...tiles];
    // Shuffle until the order differs (sentences of 2+ words).
    for (var tries = 0; tries < 5 && shuffled.join(' ') == tiles.join(' ') && tiles.length > 1; tries++) {
      shuffled.shuffle(_random);
    }
    return WordOrderExercise(sentence: sentence, tiles: shuffled);
  }
}
