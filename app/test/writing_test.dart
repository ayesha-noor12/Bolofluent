import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/features/writing/writing_editor_screen.dart';
import 'package:app/features/writing/writing_models.dart';
import 'package:app/features/writing/writing_result_screen.dart';

final fakeResult = WritingResult(
  wordCount: 31,
  score: 76,
  estimatedLevel: 'A2',
  levelConfidence: 0.8,
  levelSource: 'fake',
  errorCount: 1,
  warningCount: 1,
  correctedText: 'I went home.',
  issues: [
    WritingIssue(offset: 0, length: 1, category: 'capitalisation', severity: 'error',
        message: 'Use capital I.', suggestion: 'I'),
    WritingIssue(offset: 2, length: 3, category: 'style', severity: 'warning',
        message: 'Consider another word.'),
  ],
);

// FilledButton.icon creates a subclass, so we match "is FilledButton"
Finder filledButton() => find.byWidgetPredicate((widget) => widget is FilledButton);

void main() {
  test('countWords ignores lone punctuation', () {
    expect(countWords('Hello , world !'), 2);
  });

  testWidgets('Check button unlocks only at 30 words', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: WritingEditorScreen(topic: 'Test', checkText: (_) async => fakeResult),
    ));
    FilledButton button() => tester.widget<FilledButton>(filledButton());

    expect(button().onPressed, isNull);

    await tester.enterText(find.byType(TextField), List.filled(29, 'word').join(' '));
    await tester.pump();
    expect(button().onPressed, isNull);

    await tester.enterText(find.byType(TextField), List.filled(30, 'word').join(' '));
    await tester.pump();
    expect(button().onPressed, isNotNull);
  });

  testWidgets('Result screen shows the score and opens the fix', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: WritingResultScreen(topic: 'Test', text: 'i has went home.', result: fakeResult),
    ));

    expect(find.text('76'), findsOneWidget);

    await tester.ensureVisible(find.text('Use capital I.'));
    await tester.tap(find.text('Use capital I.'));
    await tester.pumpAndSettle();                   // wait for the bottom sheet animation

    expect(find.text('→ I'), findsOneWidget);
  });
}