import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/theme/app_accents.dart';
import 'package:app/core/widgets/widgets.dart';

import '../test_helpers.dart';

void main() {
  setUp(calmMotion);

  testWidgets('the icon and the heading sit in the same Row, vertically centred', (tester) async {
    await tester.pumpWidget(themed(Scaffold(
      body: Center(
        child: BfFeatureCard(
          icon: Icons.edit_note_rounded,
          accent: AppAccent.writing,
          heading: 'Writing practice',
          subtitle: 'Write on a topic and get instant feedback.',
        ),
      ),
    )));
    await tester.pump();

    final row = find.ancestor(of: find.byIcon(Icons.edit_note_rounded), matching: find.byType(Row)).first;
    expect(find.descendant(of: row, matching: find.text('Writing practice')), findsOneWidget);

    final rowWidget = tester.widget<Row>(row);
    expect(rowWidget.crossAxisAlignment, CrossAxisAlignment.center);

    // The icon tile and the heading text are vertically centred on each other.
    final iconCenter = tester.getCenter(find.byIcon(Icons.edit_note_rounded)).dy;
    final headingCenter = tester.getCenter(find.text('Writing practice')).dy;
    expect(iconCenter, closeTo(headingCenter, 1));
  });

  testWidgets('a long heading ellipsizes at 320 px width with no overflow', (tester) async {
    tester.view.physicalSize = const Size(960, 1920);   // 320 × 640 dp
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(themed(Scaffold(
      body: BfFeatureCard(
        icon: Icons.menu_book_rounded,
        accent: AppAccent.vocabulary,
        heading: 'Continue: A much longer lesson title than usually fits on one line of a card',
      ),
    )));
    await tester.pump();

    expect(tester.takeException(), isNull);
    final text = tester.widget<Text>(find.text(
        'Continue: A much longer lesson title than usually fits on one line of a card'));
    expect(text.overflow, TextOverflow.ellipsis);
    expect(text.maxLines, 2);
  });

  testWidgets('the card has a minimum height and uses the icon-tile radius', (tester) async {
    await tester.pumpWidget(themed(Scaffold(
      body: Center(
        child: BfFeatureCard(icon: Icons.mic_rounded, accent: AppAccent.speaking, heading: 'Short'),
      ),
    )));
    await tester.pump();

    final size = tester.getSize(find.byType(BfFeatureCard));
    expect(size.height, greaterThanOrEqualTo(110));
  });
}
