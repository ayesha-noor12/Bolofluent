import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/features/home/home_screen.dart';
import 'package:app/features/learning/demo_learning_repository.dart';
import 'package:app/features/learning/screens/journey_screen.dart';
import 'package:app/features/progress/data/demo_progress_repository.dart';
import 'package:app/features/progress/screens/progress_screen.dart';

import '../fake_auth.dart';
import '../test_helpers.dart';

HomeScreen home({VoidCallback? onOpenLearn}) => HomeScreen(
      auth: FakeAuth(profile: {'full_name': 'Sara Malik', 'daily_minutes': 10}),
      progress: DemoProgressRepository(delay: Duration.zero),
      learning: DemoLearningRepository(),
      onOpenLearn: onOpenLearn,
    );

void main() {
  setUp(calmMotion);

  testWidgets('tapping the minutes stat card opens Progress', (tester) async {
    phoneSize(tester);
    await tester.pumpWidget(themed(home()));
    await pumpABit(tester);

    final minutes = find.bySemanticsLabel('Open progress');
    expect(minutes, findsOneWidget);
    await tester.ensureVisible(minutes);
    await tester.tap(minutes, warnIfMissed: false);
    await pumpABit(tester);

    expect(find.byType(ProgressScreen), findsOneWidget);
  });

  testWidgets('tapping the lessons stat card opens Learn at the current level', (tester) async {
    phoneSize(tester);
    var opened = 0;
    await tester.pumpWidget(themed(home(onOpenLearn: () => opened++)));
    await pumpABit(tester);

    final lessons = find.bySemanticsLabel('Open my lessons');
    expect(lessons, findsOneWidget);
    await tester.ensureVisible(lessons);
    await tester.tap(lessons, warnIfMissed: false);
    await pumpABit(tester);

    expect(opened, 1);
  });

  testWidgets('with no override, the lessons stat card pushes the journey screen', (tester) async {
    phoneSize(tester);
    await tester.pumpWidget(themed(home()));
    await pumpABit(tester);

    final lessons = find.bySemanticsLabel('Open my lessons');
    await tester.ensureVisible(lessons);
    await tester.tap(lessons, warnIfMissed: false);
    await pumpABit(tester);

    expect(find.byType(JourneyScreen), findsOneWidget);
  });
}
