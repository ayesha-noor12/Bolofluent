import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/api_client.dart';
import 'package:app/core/widgets/widgets.dart';
import 'package:app/features/learning/demo_learning_repository.dart';
import 'package:app/features/quiz/demo_quiz_repository.dart';
import 'package:app/features/quiz/quiz_screen.dart';
import 'test_helpers.dart';

Future<DemoLearningRepository> learnerWithLevel1Done() async {
  final learning = DemoLearningRepository();
  for (final id in [101, 102, 103]) {
    await learning.completeLesson(id);
  }
  return learning;
}

void main() {
  setUp(calmMotion);      // no endless animations, no TTS in tests (UI_SPEC §10)

  test('Quiz is locked until all lessons are done', () async {
    final quiz = DemoQuizRepository(DemoLearningRepository());
    expect(quiz.start('level_end'), throwsA(isA<ApiException>()));
  });

  test('Passing the quiz moves the learner to Level 2', () async {
    final learning = await learnerWithLevel1Done();
    final quiz = DemoQuizRepository(learning);
    final started = await quiz.start('level_end');
    expect(started.questions.first.options, isNotEmpty);

    final result = await quiz.submit(started.attemptId, quiz.answerKey());   // all correct
    expect((result.passed, result.newLevelNumber), (true, 2));
    expect((await learning.currentLevel()).levelNumber, 2);
  });

  testWidgets('Leaving the app ends the quiz', (tester) async {
    final quiz = DemoQuizRepository(await learnerWithLevel1Done());
    await tester.pumpWidget(MaterialApp(home: QuizScreen(repository: quiz)));
    await tester.pump();                                            // quiz started
    expect(find.textContaining('Question 1 of'), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);   // home button
    await tester.pump();
    expect(find.text('The quiz ended because you left the app.'), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);  // reset for other tests
  });

  testWidgets('A question shows the timer pill, big prompt, option pills and Next', (tester) async {
    phoneSize(tester);
    final quiz = DemoQuizRepository(await learnerWithLevel1Done());
    await tester.pumpWidget(themed(QuizScreen(repository: quiz)));
    await tester.pump();

    expect(find.byType(BfTimerPill), findsOneWidget);
    expect(find.byType(BfOptionPill), findsWidgets);
    expect(find.byTooltip('Leave the quiz'), findsOneWidget);

    // Choosing an option marks it selected (no right/wrong shown during a quiz).
    await tester.tap(find.byType(BfOptionPill).first);
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.widget<BfOptionPill>(find.byType(BfOptionPill).first).state, BfOptionState.selected);
    expect(find.byIcon(Icons.check_circle_outline_rounded), findsNothing);
  });

  testWidgets('The quiz fits a 320 px phone with text scale 1.3', (tester) async {
    phoneSize(tester, textScale: 1.3);
    tester.view.physicalSize = const Size(960, 1920);       // 320 × 640 dp
    final quiz = DemoQuizRepository(await learnerWithLevel1Done());
    await tester.pumpWidget(themed(QuizScreen(repository: quiz)));
    await tester.pump();
    expect(tester.takeException(), isNull);

    final scrollable = find.byType(Scrollable);
    if (scrollable.evaluate().isNotEmpty) {
      await tester.drag(scrollable.first, const Offset(0, -2000));
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(tester.takeException(), isNull);
  });
}