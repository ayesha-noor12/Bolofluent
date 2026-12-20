import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/constants/skills.dart';
import 'package:app/core/theme/app_theme.dart';
import 'package:app/core/widgets/widgets.dart';
import 'package:app/features/placement/data/demo_placement_repository.dart';
import 'package:app/features/placement/data/placement_models.dart';
import 'package:app/features/placement/data/placement_scoring.dart';
import 'package:app/features/placement/screens/placement_intro_screen.dart';
import 'package:app/features/placement/screens/placement_result_screen.dart';
import 'package:app/features/placement/screens/placement_test_screen.dart';

import 'fake_auth.dart';
import 'test_helpers.dart';

/// A 360 × 800 dp phone.
void usePhoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

Widget app(Widget home) => MaterialApp(theme: AppTheme.light(), home: home);

Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text));
  await tester.pump();
  await tester.tap(find.text(text));
  await settle(tester);
}

DemoPlacementRepository instantRepository() =>
    DemoPlacementRepository(loadDelay: Duration.zero, checkDelay: Duration.zero);

/// Two long sentences (about 21 words each, 43 words) → writing band C1.
const longWriting =
    'When I finally travel to Japan next spring I would love to spend several quiet days '
    'exploring the old temples of Kyoto. The calm gardens, the careful craftsmanship and the '
    'long history of the city have fascinated me ever since I was a curious teenager.';

void main() {
  setUp(calmMotion);      // no endless animations, no TTS in tests (UI_SPEC §10)

  group('Scoring', () {
    test('All answers correct → C1', () async {
      final test = await instantRepository().loadTest();
      final answers = PlacementAnswers(
        choices: {for (final q in [...test.vocabulary, ...test.grammar]) q.id: q.correctIndex},
        writing: longWriting,
        spoken: {for (final s in test.speaking) s.id},
      );

      final result = PlacementScoring.score(test, answers);
      expect(result.overallBand, 'C1');
      expect(result.skillBands[Skill.vocabulary], 'C1');
      expect(result.skillBands[Skill.grammar], 'C1');
      expect(result.skillBands[Skill.writing], 'C1');
      expect(result.skillBands[Skill.speaking], 'C1');
    });

    test('All answers wrong → A1', () async {
      final test = await instantRepository().loadTest();
      final answers = PlacementAnswers(
        choices: {
          for (final q in [...test.vocabulary, ...test.grammar])
            q.id: (q.correctIndex + 1) % q.options.length,
        },
      );

      final result = PlacementScoring.score(test, answers);
      expect(result.overallBand, 'A1');
      expect(result.skillBands.values.toSet(), {'A1'});
    });

    test('A gap stops the climb: A1 and A2 right, B1 wrong, C1 right → A2', () async {
      final test = await instantRepository().loadTest();
      final answers = {
        for (final q in test.vocabulary)
          q.id: (q.band == 'B1') ? (q.correctIndex + 1) % q.options.length : q.correctIndex,
      };
      expect(PlacementScoring.choiceBand(test.vocabulary, answers), 'A2');
    });
  });

  testWidgets('Result lists the 3 display skills; the plan screen finishes setup', (tester) async {
    usePhoneSize(tester);
    final auth = FakeAuth();
    await tester.pumpWidget(app(PlacementResultScreen(
      auth: auth,
      result: PlacementResult(
        overallBand: 'B1',
        skillBands: {for (final skill in Skill.values) skill: 'B1'},
      ),
    )));
    await settle(tester);

    for (final skill in displaySkills) {
      expect(find.text(skill.label), findsOneWidget);
    }
    expect(find.text('Grammar'), findsNothing);
    expect(find.text('Pronunciation'), findsNothing);

    await tapText(tester, 'See my plan');
    expect(find.text('Your plan is ready'), findsOneWidget);
    await tapText(tester, 'Start learning');
    expect(auth.profileUpdates.single['placement_band'], 'B1');
    expect(auth.profileUpdates.single['setup_done'], isTrue);
  });

  testWidgets('Skip on the intro sets setup_done with A1', (tester) async {
    usePhoneSize(tester);
    final auth = FakeAuth();
    await tester.pumpWidget(app(PlacementIntroScreen(auth: auth, repository: instantRepository())));
    await settle(tester);

    await tapText(tester, 'Skip — start from A1');
    expect(auth.profileUpdates, [
      {'placement_band': 'A1', 'setup_done': true},
    ]);
  });

  testWidgets('The test shows a section intro, then a question that needs an answer',
      (tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(app(PlacementTestScreen(auth: FakeAuth(), repository: instantRepository())));
    await settle(tester);

    expect(find.text('PART 1 OF 4'), findsOneWidget);
    await tapText(tester, 'Start');

    expect(find.text('1 / 8'), findsOneWidget);
    BfPillButton next() => tester.widget<BfPillButton>(find.widgetWithText(BfPillButton, 'Next'));
    expect(next().onPressed, isNull);                     // nothing chosen yet

    await tapText(tester, 'green');
    expect(next().onPressed, isNotNull);
  });
}
