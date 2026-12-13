import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/api_client.dart';
import 'package:app/features/learning/demo_learning_repository.dart';
import 'package:app/features/learning/learn_screen.dart';

void main() {
  test('Quiz unlocks only after all lessons of the level', () async {
    final repo = DemoLearningRepository();
    var current = await repo.currentLevel();
    expect(current.quizUnlocked, isFalse);
    for (final lesson in current.lessons) {
      await repo.completeLesson(lesson.lessonId);
    }
    current = await repo.currentLevel();
    expect(current.quizUnlocked, isTrue);
  });

  test('Lessons of the next level are locked', () async {
    final repo = DemoLearningRepository();
    expect(repo.lesson(201), throwsA(isA<ApiException>()));
  });

  testWidgets('Learn screen shows my level and lessons', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: LearnScreen(repository: DemoLearningRepository())),
    );
    await tester.pumpAndSettle();

    expect(find.text('Level 1'), findsOneWidget);
    expect(find.text('Family words'), findsOneWidget);

    // The quiz button is at the bottom of the list → scroll until it is built and visible
    final quizButton = find.text('Finish all lessons to unlock the quiz');
    await tester.scrollUntilVisible(quizButton, 200);
    expect(quizButton, findsOneWidget);
  });
}
