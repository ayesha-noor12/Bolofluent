import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/constants/skills.dart';
import 'package:app/core/widgets/widgets.dart';
import 'package:app/features/placement/data/placement_models.dart';
import 'package:app/features/placement/screens/placement_result_screen.dart';
import 'package:app/features/progress/data/demo_progress_repository.dart';
import 'package:app/features/progress/screens/progress_screen.dart';

import '../fake_auth.dart';
import '../test_helpers.dart';

void main() {
  setUp(calmMotion);

  testWidgets('Progress: the radar shows exactly Vocabulary, Writing, Speaking', (tester) async {
    phoneSize(tester);
    await tester.pumpWidget(themed(ProgressScreen(repository: DemoProgressRepository(delay: Duration.zero))));
    await pumpABit(tester);

    expect(find.byType(BfRadarChart), findsOneWidget);
    final chart = tester.widget<BfRadarChart>(find.byType(BfRadarChart));
    expect(chart.labels, ['Vocabulary', 'Writing', 'Speaking']);
    expect(find.text('Grammar'), findsNothing);
    expect(find.text('Pronunciation'), findsNothing);
  });

  testWidgets('Placement result: the skill list shows exactly Vocabulary, Writing, Speaking', (tester) async {
    phoneSize(tester);
    await tester.pumpWidget(themed(PlacementResultScreen(
      auth: FakeAuth(),
      result: PlacementResult(overallBand: 'B1', skillBands: {for (final s in Skill.values) s: 'B1'}),
    )));
    await pumpABit(tester);

    for (final skill in displaySkills) {
      expect(find.text(skill.label), findsOneWidget);
    }
    expect(find.text('Grammar'), findsNothing);
    expect(find.text('Pronunciation'), findsNothing);
  });
}
