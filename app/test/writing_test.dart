import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/widgets/widgets.dart';
import 'package:app/features/writing/writing_editor_screen.dart';
import 'package:app/features/writing/writing_models.dart';
import 'package:app/features/writing/writing_result_screen.dart';
import 'test_helpers.dart';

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

void main() {
  setUp(calmMotion);      // no endless animations, no TTS in tests (UI_SPEC §10)

  test('countWords ignores lone punctuation', () {
    expect(countWords('Hello , world !'), 2);
  });

  testWidgets('Check button unlocks only at 30 words', (tester) async {
    phoneSize(tester);
    await tester.pumpWidget(themed(WritingEditorScreen(topic: 'Test', checkText: (_) async => fakeResult)));
    BfPillButton button() => tester.widget<BfPillButton>(find.widgetWithText(BfPillButton, 'Check my writing'));

    expect(button().onPressed, isNull);

    await tester.enterText(find.byType(TextField), List.filled(29, 'word').join(' '));
    await tester.pump();
    expect(button().onPressed, isNull);

    await tester.enterText(find.byType(TextField), List.filled(30, 'word').join(' '));
    await tester.pump();
    expect(button().onPressed, isNotNull);
    expect(find.text('30 words · good length'), findsOneWidget);
  });

  testWidgets('Result screen shows the score, counts with words, and opens the fix', (tester) async {
    phoneSize(tester);
    await tester.pumpWidget(themed(WritingResultScreen(topic: 'Test', text: 'i has went home.', result: fakeResult)));
    await pumpABit(tester);

    expect(find.text('76'), findsOneWidget);
    expect(find.text('1 error'), findsOneWidget);
    expect(find.text('1 warning'), findsOneWidget);

    await tapOn(tester, 'Use capital I.');
    expect(find.text('→ I'), findsOneWidget);
  });

  testWidgets('Corrected text tab shows the corrected version', (tester) async {
    phoneSize(tester);
    await tester.pumpWidget(themed(WritingResultScreen(topic: 'Test', text: 'i has went home.', result: fakeResult)));
    await pumpABit(tester);

    await tapOn(tester, 'Corrected text');
    expect(find.text('I went home.'), findsOneWidget);
  });
}
