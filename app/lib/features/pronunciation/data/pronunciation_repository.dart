import '../../../core/repositories.dart';
import 'pronunciation_models.dart';

/// Pronunciation coach data. The real version will send audio to the speech server;
/// the demo returns realistic marks so the whole flow can be shown.
abstract class PronunciationRepository {
  Future<List<PracticeSound>> sounds();
  Future<List<DrillWord>> drill(String soundId);

  /// [attempt] starts at 0 for each word.
  Future<WordResult> assess(String soundId, DrillWord word, int attempt);
}

class DemoPronunciationRepository implements PronunciationRepository {
  DemoPronunciationRepository({this.delay = const Duration(milliseconds: 600)});

  final Duration delay;

  static const _sounds = [
    PracticeSound(
      id: 'th',
      symbol: '/θ/',
      name: 'th as in think',
      tip: 'Put the tip of your tongue between your teeth and blow air gently. No voice.',
      score: 54,
      previousScore: 41,
    ),
    PracticeSound(
      id: 'v',
      symbol: '/v/',
      name: 'v as in very',
      tip: 'Touch your top teeth to your bottom lip and use your voice. Do not close both lips.',
      score: 62,
      previousScore: 58,
    ),
    PracticeSound(
      id: 'z',
      symbol: '/z/',
      name: 'z as in zoo',
      tip: 'Make an "s" sound and add your voice. You should feel a buzz.',
      score: 71,
      previousScore: 66,
    ),
    PracticeSound(
      id: 'ae',
      symbol: '/æ/',
      name: 'a as in cat',
      tip: 'Open your mouth wide and keep your tongue low and forward.',
      score: 83,
      previousScore: 80,
    ),
  ];

  static const _words = <String, List<DrillWord>>{
    'th': [
      DrillWord(word: 'think', ipa: '/θɪŋk/', parts: [WordPart('th', focus: true), WordPart('i'), WordPart('nk')]),
      DrillWord(word: 'three', ipa: '/θriː/', parts: [WordPart('th', focus: true), WordPart('r'), WordPart('ee')]),
      DrillWord(word: 'bath', ipa: '/bɑːθ/', parts: [WordPart('b'), WordPart('a'), WordPart('th', focus: true)]),
      DrillWord(word: 'Thursday', ipa: '/ˈθɜːzdeɪ/', parts: [WordPart('Th', focus: true), WordPart('urs'), WordPart('day')]),
    ],
    'v': [
      DrillWord(word: 'very', ipa: '/ˈveri/', parts: [WordPart('v', focus: true), WordPart('e'), WordPart('ry')]),
      DrillWord(word: 'voice', ipa: '/vɔɪs/', parts: [WordPart('v', focus: true), WordPart('oi'), WordPart('ce')]),
      DrillWord(word: 'seven', ipa: '/ˈsevn/', parts: [WordPart('se'), WordPart('v', focus: true), WordPart('en')]),
      DrillWord(word: 'village', ipa: '/ˈvɪlɪdʒ/', parts: [WordPart('v', focus: true), WordPart('ill'), WordPart('age')]),
    ],
    'z': [
      DrillWord(word: 'zoo', ipa: '/zuː/', parts: [WordPart('z', focus: true), WordPart('oo')]),
      DrillWord(word: 'easy', ipa: '/ˈiːzi/', parts: [WordPart('ea'), WordPart('s', focus: true), WordPart('y')]),
      DrillWord(word: 'music', ipa: '/ˈmjuːzɪk/', parts: [WordPart('mu'), WordPart('s', focus: true), WordPart('ic')]),
    ],
    'ae': [
      DrillWord(word: 'cat', ipa: '/kæt/', parts: [WordPart('c'), WordPart('a', focus: true), WordPart('t')]),
      DrillWord(word: 'apple', ipa: '/ˈæpl/', parts: [WordPart('a', focus: true), WordPart('pple')]),
      DrillWord(word: 'black', ipa: '/blæk/', parts: [WordPart('bl'), WordPart('a', focus: true), WordPart('ck')]),
    ],
  };

  @override
  Future<List<PracticeSound>> sounds() async {
    await Future<void>.delayed(delay);
    return List.of(_sounds)..sort((a, b) => a.score.compareTo(b.score));
  }

  @override
  Future<List<DrillWord>> drill(String soundId) async {
    await Future<void>.delayed(delay);
    final words = _words[soundId];
    if (words == null) throw StateError('Unknown sound');
    return words;
  }

  @override
  Future<WordResult> assess(String soundId, DrillWord word, int attempt) async {
    await Future<void>.delayed(delay);
    return demoMarks(_sounds.firstWhere((s) => s.id == soundId), word, attempt);
  }

  /// First try: the trained sound is "Try again" (or "Almost" for strong sounds); then "Almost"; then "Good".
  static WordResult demoMarks(PracticeSound sound, DrillWord word, int attempt) {
    SoundMark focusMark;
    if (attempt >= 2 || (attempt == 1 && !sound.isWeak)) {
      focusMark = SoundMark.good;
    } else if (attempt == 1 || !sound.isWeak) {
      focusMark = SoundMark.close;
    } else {
      focusMark = SoundMark.miss;
    }
    return WordResult(
      word: word.word,
      parts: [
        for (final p in word.parts) MarkedPart(p.text, p.focus ? focusMark : SoundMark.good, focus: p.focus),
      ],
      hint: focusMark == SoundMark.good ? null : sound.tip,
    );
  }
}

/// The app's pronunciation repository (chosen in [Repositories]; no backend API → demo).
PronunciationRepository pronunciationRepository() => Repositories.pronunciation();
