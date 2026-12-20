import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/constants/skills.dart';
import 'package:app/core/widgets/bf_pill_button.dart';
import 'package:app/features/learning/screens/journey_screen.dart';
import 'package:app/features/learning/screens/smart_review_screen.dart';
import 'package:app/features/progress/data/demo_progress_repository.dart';
import 'package:app/features/progress/screens/skill_detail_screen.dart';
import 'package:app/features/pronunciation/screens/pronunciation_home_screen.dart';
import 'package:app/features/speaking/screens/speaking_home_screen.dart';
import 'package:app/features/writing/writing_start_screen.dart';
import '../test_helpers.dart';

DemoProgressRepository _repo() => DemoProgressRepository(delay: Duration.zero, now: () => DateTime(2026, 12, 15, 10));

void main() {
  setUp(calmMotion);

  group('Skill detail', () {
    testWidgets('"Continue my lessons" opens Learn, with no tab shell around it', (tester) async {
      phoneSize(tester);
      await tester.pumpWidget(themed(SkillDetailScreen(skill: Skill.grammar, repository: _repo())));
      await pumpABit(tester);

      final button = find.text('Continue my lessons');
      await tester.ensureVisible(button);
      await pumpABit(tester);
      await tester.tap(button);
      await pumpABit(tester);

      expect(find.byType(JourneyScreen), findsOneWidget);
    });

    const expected = {
      Skill.vocabulary: SmartReviewScreen,
      Skill.grammar: JourneyScreen,
      Skill.writing: WritingStartScreen,
      Skill.speaking: SpeakingHomeScreen,
      Skill.pronunciation: PronunciationHomeScreen,
    };
    for (final entry in expected.entries) {
      testWidgets('${entry.key.name}\'s practice button opens its screen', (tester) async {
        phoneSize(tester);
        await tester.pumpWidget(themed(SkillDetailScreen(skill: entry.key, repository: _repo())));
        await pumpABit(tester);
        final button = find.byType(BfPillButton);
        await tester.ensureVisible(button);
        await pumpABit(tester);
        await tester.tap(button);
        await pumpABit(tester, const Duration(seconds: 1));
        expect(find.byType(entry.value), findsOneWidget);
      });
    }
  });
}
