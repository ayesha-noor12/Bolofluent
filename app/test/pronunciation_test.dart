import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/widgets/widgets.dart';
import 'package:app/features/pronunciation/data/pronunciation_models.dart';
import 'package:app/features/pronunciation/data/pronunciation_repository.dart';
import 'package:app/features/pronunciation/screens/pronunciation_drill_screen.dart';
import 'package:app/features/pronunciation/screens/pronunciation_home_screen.dart';
import 'test_helpers.dart';

const _weak = PracticeSound(id: 'th', symbol: '/θ/', name: 'th as in think', tip: 'Tongue between teeth.', score: 54, previousScore: 41);
const _strong = PracticeSound(id: 'ae', symbol: '/æ/', name: 'a as in cat', tip: 'Open wide.', score: 83, previousScore: 80);
const _think = DrillWord(word: 'think', ipa: '/θɪŋk/', parts: [WordPart('th', focus: true), WordPart('i'), WordPart('nk')]);

void main() {
  setUp(calmMotion);

  group('Pronunciation scoring', () {
    test('a word score is the average of its sound marks', () {
      const r = WordResult(word: 'think', parts: [
        MarkedPart('th', SoundMark.miss, focus: true),
        MarkedPart('i', SoundMark.good),
        MarkedPart('nk', SoundMark.good),
      ]);
      expect(r.score, 73);               // (20 + 100 + 100) / 3
      expect(r.passed, isFalse);
      const all = WordResult(word: 'x', parts: [MarkedPart('x', SoundMark.good)]);
      expect(all.score, 100);
      expect(all.passed, isTrue);
      expect(const WordResult(word: '', parts: []).score, 0);
    });

    test('a weak sound goes Try again → Almost → Good over three tries', () {
      SoundMark focusOn(int attempt) =>
          DemoPronunciationRepository.demoMarks(_weak, _think, attempt).parts.firstWhere((p) => p.focus).mark;
      expect(focusOn(0), SoundMark.miss);
      expect(focusOn(1), SoundMark.close);
      expect(focusOn(2), SoundMark.good);
      expect(DemoPronunciationRepository.demoMarks(_weak, _think, 0).hint, _weak.tip);
      expect(DemoPronunciationRepository.demoMarks(_weak, _think, 2).hint, isNull);
    });

    test('a strong sound is Almost first, then Good', () {
      final first = DemoPronunciationRepository.demoMarks(_strong, _think, 0);
      final second = DemoPronunciationRepository.demoMarks(_strong, _think, 1);
      expect(first.parts.first.mark, SoundMark.close);
      expect(second.parts.first.mark, SoundMark.good);
      // Sounds that are not trained are always good.
      expect(first.parts.where((p) => !p.focus).every((p) => p.mark == SoundMark.good), isTrue);
    });

    test('sound change and the drill summary average', () {
      expect(_weak.change, 13);
      expect(_weak.isWeak, isTrue);
      expect(_strong.isWeak, isFalse);
      final summary = DrillSummary(sound: _weak, bestScores: {'think': 73, 'three': 87, 'bath': 100});
      expect(summary.average, 87);
    });

    test('the demo lists the weakest sound first', () async {
      final sounds = await DemoPronunciationRepository(delay: Duration.zero).sounds();
      for (var i = 1; i < sounds.length; i++) {
        expect(sounds[i - 1].score <= sounds[i].score, isTrue);
      }
    });
  });

  group('Pronunciation screens', () {
    testWidgets('home shows the sounds and the next one to train', (tester) async {
      phoneSize(tester);
      await tester.pumpWidget(themed(PronunciationHomeScreen(repository: DemoPronunciationRepository(delay: Duration.zero))));
      await pumpABit(tester);
      expect(find.text('Pronunciation coach'), findsOneWidget);
      expect(find.text('Train /θ/ next'), findsOneWidget);
      // The sound list sits under the hero and the next-drill card.
      await tester.scrollUntilVisible(find.text('th as in think'), 200, scrollable: find.byType(Scrollable).first);
      expect(find.text('th as in think'), findsOneWidget);
    });

    testWidgets('drill: record, see marks with words, try again, then finish', (tester) async {
      phoneSize(tester);
      final repo = DemoPronunciationRepository(delay: Duration.zero);
      await tester.pumpWidget(themed(PronunciationDrillScreen(sound: _weak, repository: repo)));
      await pumpABit(tester);
      expect(find.text('Word 1 of 4'), findsOneWidget);

      Future<void> record() async {
        await tester.tap(find.byType(BfRecordButton));
        await tester.pump();
        await tester.tap(find.byType(BfRecordButton));
        await pumpABit(tester);
      }

      await record();
      expect(find.text('"th" try again'), findsOneWidget);     // colour is never alone: icon + word
      expect(find.text('Next word'), findsOneWidget);

      await record();
      expect(find.text('"th" almost'), findsOneWidget);

      for (var i = 0; i < 3; i++) {
        await tapOn(tester, 'Next word');
        await record();
      }
      expect(find.text('See results'), findsOneWidget);
      await tapOn(tester, 'See results');
      await pumpABit(tester);
      expect(find.text('Drill complete'), findsOneWidget);
      expect(find.text('/θ/ practice done'), findsOneWidget);
    });
  });
}
