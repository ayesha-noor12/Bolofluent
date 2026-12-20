import '../../../core/repositories.dart';
import 'exercises.dart';

/// A word the learner has met, with its spaced-repetition strength.
class SavedWord {
  const SavedWord({
    required this.word,
    required this.meaning,
    required this.example,
    required this.band,
    required this.topic,
    required this.strength,
    required this.dueInDays,
    this.phonetic,
  });

  final String word;
  final String meaning;
  final String example;
  final String band;
  final String topic;
  final int strength;          // 0 (new) … 5 (mastered)
  final int dueInDays;         // 0 or less = due now
  final String? phonetic;

  bool get isDue => dueInDays <= 0;

  SavedWord reviewed(bool remembered) => SavedWord(
        word: word, meaning: meaning, example: example, band: band, topic: topic, phonetic: phonetic,
        strength: remembered ? (strength + 1).clamp(0, 5) : (strength - 1).clamp(0, 5),
        dueInDays: nextInterval(remembered ? strength + 1 : 0),
      );

  /// Spaced repetition: 1, 2, 4, 7, 14, 30 days (pure, unit-tested).
  static int nextInterval(int strength) => const [1, 2, 4, 7, 14, 30][strength.clamp(0, 5)];
}

class GrammarTopic {
  const GrammarTopic({
    required this.title,
    required this.band,
    required this.summary,
    required this.rule,
    required this.examples,
    required this.mistake,
    required this.fix,
  });

  final String title;
  final String band;
  final String summary;
  final String rule;
  final List<String> examples;
  final String mistake;
  final String fix;
}

/// Words and grammar for My words, Grammar library and Smart review.
abstract class WordBankRepository {
  Future<List<SavedWord>> words();
  Future<List<GrammarTopic>> grammar();
  Future<void> saveReview(Map<String, bool> results);     // word → remembered?
}

/// Builds a short review from due words: meaning choice, then type the word.
List<Exercise> buildReview(List<SavedWord> due, {int max = 8}) {
  final words = due.take(max).toList();
  final steps = <Exercise>[];
  for (var i = 0; i < words.length; i++) {
    final w = words[i];
    if (i.isEven) {
      final others = [for (final o in words) if (o != w) o.meaning];
      final options = [w.meaning, ...others.take(3)];
      // Rotate so the right answer is not always first (deterministic).
      final shift = i % options.length;
      final rotated = [...options.sublist(shift), ...options.sublist(0, shift)];
      steps.add(ChoiceExercise(style: ChoiceStyle.meaning, prompt: w.word, options: rotated,
          answerIndex: rotated.indexOf(w.meaning)));
    } else {
      steps.add(TypeWordExercise(meaning: w.meaning, word: w.word));
    }
  }
  return steps;
}

class DemoWordBankRepository implements WordBankRepository {
  DemoWordBankRepository({this.delay = const Duration(milliseconds: 300)});

  final Duration delay;

  final List<SavedWord> _words = [
    const SavedWord(word: 'mother', meaning: 'your female parent', example: 'My mother is a teacher.', band: 'A1', topic: 'Family', strength: 4, dueInDays: 3, phonetic: '/ˈmʌð.ər/'),
    const SavedWord(word: 'brother', meaning: 'a boy with the same parents as you', example: 'I have one brother.', band: 'A1', topic: 'Family', strength: 2, dueInDays: 0, phonetic: '/ˈbrʌð.ər/'),
    const SavedWord(word: 'grandfather', meaning: 'the father of your mother or father', example: 'My grandfather is 70.', band: 'A1', topic: 'Family', strength: 1, dueInDays: 0, phonetic: '/ˈɡræn.fɑː.ðər/'),
    const SavedWord(word: 'tall', meaning: 'higher than most people', example: 'My father is tall.', band: 'A1', topic: 'People', strength: 3, dueInDays: -1, phonetic: '/tɔːl/'),
    const SavedWord(word: 'kind', meaning: 'nice and caring to others', example: 'My sister is very kind.', band: 'A1', topic: 'People', strength: 2, dueInDays: 0, phonetic: '/kaɪnd/'),
    const SavedWord(word: 'young', meaning: 'not old', example: 'My cousin is young.', band: 'A1', topic: 'People', strength: 5, dueInDays: 12, phonetic: '/jʌŋ/'),
    const SavedWord(word: 'bread', meaning: 'a food made from flour and baked', example: 'I eat bread for breakfast.', band: 'A1', topic: 'Food', strength: 1, dueInDays: 0, phonetic: '/bred/'),
    const SavedWord(word: 'thirsty', meaning: 'wanting to drink something', example: 'I am thirsty after the game.', band: 'A2', topic: 'Food', strength: 0, dueInDays: 0, phonetic: '/ˈθɜː.sti/'),
    const SavedWord(word: 'appointment', meaning: 'a fixed time to meet someone', example: 'I have a doctor’s appointment at 3.', band: 'A2', topic: 'Daily life', strength: 1, dueInDays: 1, phonetic: '/əˈpɔɪnt.mənt/'),
    const SavedWord(word: 'neighbour', meaning: 'a person who lives next to you', example: 'Our neighbour has a big dog.', band: 'A2', topic: 'Places', strength: 3, dueInDays: 5, phonetic: '/ˈneɪ.bər/'),
  ];

  static const List<GrammarTopic> _grammar = [
    GrammarTopic(title: "Verb 'to be'", band: 'A1', summary: 'am, is, are',
        rule: 'Use am with I, is with he/she/it, and are with you/we/they.',
        examples: ['I am a student.', 'She is happy.', 'They are at home.'],
        mistake: 'She are happy.', fix: 'She is happy.'),
    GrammarTopic(title: 'There is / there are', band: 'A1', summary: 'Saying what exists',
        rule: "Use 'there is' for one thing and 'there are' for many things.",
        examples: ['There is a cat in the garden.', 'There are two chairs in the room.'],
        mistake: 'There is two chairs.', fix: 'There are two chairs.'),
    GrammarTopic(title: 'Present simple', band: 'A1', summary: 'Habits and facts',
        rule: 'Add -s to the verb with he, she and it: she works, he plays.',
        examples: ['I work in a bank.', 'He plays football on Sundays.'],
        mistake: 'He play football.', fix: 'He plays football.'),
    GrammarTopic(title: 'Past simple', band: 'A2', summary: 'Finished actions',
        rule: 'Use the past simple for finished actions at a finished time (yesterday, last year).',
        examples: ['I visited my aunt yesterday.', 'We saw a film last night.'],
        mistake: 'I have seen him yesterday.', fix: 'I saw him yesterday.'),
    GrammarTopic(title: 'Prepositions of time', band: 'A2', summary: 'in, on, at',
        rule: 'on + days and dates, in + months and years, at + clock times.',
        examples: ['See you on Monday.', 'My birthday is in May.', 'The class starts at 9.'],
        mistake: 'See you in Monday.', fix: 'See you on Monday.'),
    GrammarTopic(title: 'Present perfect', band: 'B1', summary: 'Experience and results',
        rule: 'have/has + past participle, for experiences and actions with a result now.',
        examples: ['I have been to Lahore.', 'She has finished her homework.'],
        mistake: 'I have went there.', fix: 'I have gone there.'),
  ];

  Future<T> _wait<T>(T value) async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    return value;
  }

  @override
  Future<List<SavedWord>> words() => _wait(List.unmodifiable(_words));

  @override
  Future<List<GrammarTopic>> grammar() => _wait(_grammar);

  @override
  Future<void> saveReview(Map<String, bool> results) async {
    for (var i = 0; i < _words.length; i++) {
      final remembered = results[_words[i].word];
      if (remembered != null) _words[i] = _words[i].reviewed(remembered);
    }
    await _wait(null);
  }
}

/// The app's word bank (chosen in [Repositories]; no backend API → demo).
WordBankRepository wordBankRepository() => Repositories.wordBank();
