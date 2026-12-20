import '../../../core/demo_store.dart';
import 'placement_models.dart';
import 'placement_repository.dart';
import 'placement_scoring.dart';

/// Demo placement test: an original question bank spread over A1–C1, scored on the phone.
/// Small delays make loading and "Checking your answers" feel like a real server.
class DemoPlacementRepository implements PlacementRepository {
  DemoPlacementRepository({
    this.loadDelay = const Duration(milliseconds: 600),
    this.checkDelay = const Duration(milliseconds: 1500),
    this.store,
  });

  final Duration loadDelay;
  final Duration checkDelay;

  /// The shared demo state: a result sets the demo learner's level (null = don't).
  final DemoStore? store;

  static ChoiceQuestion _vocab(String id, String band, String prompt, List<String> options, int correct) =>
      ChoiceQuestion(id: id, section: PlacementSection.vocabulary, band: band, prompt: prompt,
          options: options, correctIndex: correct);

  static ChoiceQuestion _grammar(String id, String band, String prompt, List<String> options, int correct) =>
      ChoiceQuestion(id: id, section: PlacementSection.grammar, band: band, prompt: prompt,
          options: options, correctIndex: correct);

  /// 8 vocabulary questions: A1 ×2, A2 ×2, B1 ×2, B2 ×1, C1 ×1.
  static final List<ChoiceQuestion> vocabulary = [
    _vocab('v1', 'A1', 'Which word is a colour?', ['table', 'green', 'run', 'happy'], 1),
    _vocab('v2', 'A1', 'I drink a cup of ___ every morning.', ['bread', 'coffee', 'chair', 'shoe'], 1),
    _vocab('v3', 'A2', "The opposite of 'expensive' is…", ['cheap', 'heavy', 'quiet', 'late'], 0),
    _vocab('v4', 'A2', 'You keep milk cold in the…', ['oven', 'fridge', 'sink', 'drawer'], 1),
    _vocab('v5', 'B1', 'She was ___ to hear that she got the job.',
        ['delighted', 'annoyed', 'bored', 'ashamed'], 0),
    _vocab('v6', 'B1', "To 'postpone' a meeting means to…",
        ['cancel it', 'move it to a later time', 'start it early', 'record it'], 1),
    _vocab('v7', 'B2', 'The new rule had a ___ effect on sales: they fell sharply.',
        ['detrimental', 'beneficial', 'negligible', 'temporary'], 0),
    _vocab('v8', 'C1', 'Her argument was so ___ that nobody could find a flaw in it.',
        ['cogent', 'tentative', 'convoluted', 'superficial'], 0),
  ];

  /// 8 grammar questions: A1 ×2, A2 ×2, B1 ×2, B2 ×1, C1 ×1.
  static final List<ChoiceQuestion> grammar = [
    _grammar('g1', 'A1', 'She ___ a teacher.', ['am', 'is', 'are', 'be'], 1),
    _grammar('g2', 'A1', 'I ___ football on Sundays.', ['plays', 'play', 'playing', 'to play'], 1),
    _grammar('g3', 'A2', 'Yesterday we ___ to the beach.', ['go', 'goes', 'went', 'gone'], 2),
    _grammar('g4', 'A2', 'This book is ___ than that one.',
        ['more interesting', 'most interesting', 'interestinger', 'as interesting'], 0),
    _grammar('g5', 'B1', 'I have lived here ___ 2019.', ['for', 'since', 'from', 'during'], 1),
    _grammar('g6', 'B1', 'If it rains tomorrow, we ___ at home.',
        ['stay', 'would stay', 'will stay', 'stayed'], 2),
    _grammar('g7', 'B2', 'By the time we arrived, the film ___.',
        ['already started', 'had already started', 'has already started', 'was already start'], 1),
    _grammar('g8', 'C1', 'Not only ___ late, but he also forgot the tickets.',
        ['he was', 'was he', 'he is', 'did he be'], 1),
  ];

  static const WritingPrompt writing = WritingPrompt(
    prompt: 'Describe a place you would like to visit and explain why it interests you.',
    minWords: 30,
  );

  static const List<SpeakingSentence> speaking = [
    SpeakingSentence(id: 's1', band: 'A2', text: 'I usually walk to work when the weather is nice.'),
    SpeakingSentence(id: 's2', band: 'B1',
        text: 'Could you tell me how to get to the nearest train station?'),
    SpeakingSentence(id: 's3', band: 'B2',
        text: 'Although the project was difficult, our team finished it ahead of schedule.'),
  ];

  /// A natural-looking speech envelope for the recording animation.
  static const List<double> _waveform = [
    0.15, 0.35, 0.6, 0.45, 0.8, 0.55, 0.3, 0.7, 0.9, 0.5, 0.25, 0.4,
    0.65, 0.85, 0.6, 0.35, 0.2, 0.5, 0.75, 0.45, 0.3, 0.55, 0.7, 0.4,
  ];

  @override
  Future<PlacementTest> loadTest() async {
    await Future<void>.delayed(loadDelay);
    return PlacementTest(
      vocabulary: vocabulary,
      grammar: grammar,
      writing: writing,
      speaking: speaking,
      waveform: _waveform,
    );
  }

  @override
  Future<PlacementResult> submit(PlacementTest test, PlacementAnswers answers) async {
    await Future<void>.delayed(checkDelay);
    final result = PlacementScoring.score(test, answers);
    store?.setPlacementBand(result.overallBand);
    return result;
  }
}
