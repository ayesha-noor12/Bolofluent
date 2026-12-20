import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/constants/skills.dart';
import 'package:app/core/widgets/widgets.dart';
import 'package:app/features/speaking/data/speaking_models.dart';
import 'package:app/features/speaking/data/speaking_repository.dart';
import 'package:app/features/speaking/screens/conversation_screen.dart';
import 'package:app/features/speaking/screens/speaking_home_screen.dart';
import 'test_helpers.dart';

void main() {
  setUp(calmMotion);

  group('Speaking data', () {
    test('overall is the rounded average of the four scores', () {
      const f = SpeakingFeedback(
        scores: {'Fluency': 70, 'Grammar': 61, 'Vocabulary': 80, 'Pronunciation': 64},
        wordsPerMinute: 90,
        tips: [],
        strength: '',
      );
      expect(f.overall, 69);          // 275 / 4 = 68.75
      const empty = SpeakingFeedback(scores: {}, wordsPerMinute: 0, tips: [], strength: '');
      expect(empty.overall, 0);
    });

    test('the demo gives every scenario an opening, transcripts and feedback with tips', () async {
      final repo = DemoSpeakingRepository(delay: Duration.zero);
      final scenarios = await repo.scenarios();
      expect(scenarios, isNotEmpty);
      for (final s in scenarios) {
        expect(await repo.opening(s.id), isNotEmpty);
        final turns = [for (var i = 0; i < s.turns; i++) await repo.transcribe(s.id, i)];
        expect(turns.every((t) => t.isNotEmpty), isTrue);
        final feedback = await repo.feedback(s.id, turns);
        expect(feedback.tips, isNotEmpty);
        expect(feedback.tips.first.skill, isA<Skill>());
        expect(feedback.overall, inInclusiveRange(0, 100));
      }
    });

    test('finished sessions are added to the top of the history', () async {
      final repo = DemoSpeakingRepository(delay: Duration.zero);
      final before = (await repo.history()).length;
      await repo.feedback('food', ['a', 'b', 'c']);
      final after = await repo.history();
      expect(after.length, before + 1);
      expect(after.first.title, 'Ordering food');
    });
  });

  group('Speaking screens', () {
    testWidgets('home lists the scenarios', (tester) async {
      phoneSize(tester);
      await tester.pumpWidget(themed(SpeakingHomeScreen(repository: DemoSpeakingRepository(delay: Duration.zero))));
      await pumpABit(tester);
      expect(find.text('AI Speaking'), findsOneWidget);
      expect(find.text('Ordering food'), findsOneWidget);
      expect(find.text('Choose a situation'), findsOneWidget);
    });

    testWidgets('a full conversation: record three answers, then see the feedback', (tester) async {
      phoneSize(tester);
      final repo = DemoSpeakingRepository(delay: Duration.zero);
      final scenario = (await repo.scenarios()).first;
      await tester.pumpWidget(themed(ConversationScreen(scenario: scenario, repository: repo)));
      await pumpABit(tester);
      expect(find.text('Tap the mic and answer'), findsOneWidget);

      for (var turn = 0; turn < scenario.turns; turn++) {
        await tester.tap(find.byType(BfRecordButton));          // start
        await tester.pump(const Duration(seconds: 2));
        expect(find.textContaining('Listening…'), findsOneWidget);
        await tester.tap(find.byType(BfRecordButton));          // stop → transcript → AI reply
        await pumpABit(tester);
      }
      expect(find.byType(BfChatBubble), findsAtLeastNWidgets(scenario.turns + 1));
      expect(find.text('Get my feedback'), findsOneWidget);

      await tester.tap(find.text('Get my feedback'));
      await pumpABit(tester);
      await pumpABit(tester);
      expect(find.text('Your feedback'), findsOneWidget);
      expect(find.text('What went well'), findsOneWidget);
      expect(find.byType(BfTipCard), findsWidgets);
    });

    testWidgets('closing before speaking leaves without asking', (tester) async {
      phoneSize(tester);
      final repo = DemoSpeakingRepository(delay: Duration.zero);
      final scenario = (await repo.scenarios()).first;
      await tester.pumpWidget(themed(SpeakingHomeScreen(repository: repo)));
      await pumpABit(tester);
      await tapOn(tester, scenario.title);                   // the list sits under the assistant card
      expect(find.byType(ConversationScreen), findsOneWidget);
      await tester.tap(find.byTooltip('Close'));
      await pumpABit(tester);
      expect(find.byType(ConversationScreen), findsNothing);
    });
  });
}
