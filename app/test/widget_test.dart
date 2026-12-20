import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/widgets/widgets.dart';
import 'package:app/features/home/home_screen.dart';
import 'package:app/features/home/widgets/home_header.dart';
import 'package:app/features/home/widgets/water_ring.dart';
import 'package:app/features/learning/demo_learning_repository.dart';
import 'package:app/features/progress/data/demo_progress_repository.dart';

import 'fake_auth.dart';
import 'test_helpers.dart';

HomeScreen home({VoidCallback? onOpenLearn, VoidCallback? onOpenPractice}) => HomeScreen(
      auth: FakeAuth(profile: {'full_name': 'Sara Malik', 'daily_minutes': 10}),
      progress: DemoProgressRepository(delay: Duration.zero),
      learning: DemoLearningRepository(),
      onOpenLearn: onOpenLearn,
      onOpenPractice: onOpenPractice,
    );

/// The content blocks of Home: everything wrapped in an entrance animation.
Finder homeBlocks() => find.byType(BfEntrance);

void main() {
  setUp(calmMotion);      // no endless animations, no TTS in tests (UI_SPEC §10)

  group('Water ring geometry', () {
    test('surface rises as the goal fills', () {
      expect(WaterGeometry.surfaceY(100, 0), 100);
      expect(WaterGeometry.surfaceY(100, 0.5), 50);
      expect(WaterGeometry.surfaceY(100, 1), 0);
      expect(WaterGeometry.surfaceY(100, 2), 0);          // clamped
    });

    test('the wave stays close to the surface', () {
      const size = Size(100, 100);
      final path = WaterGeometry.wavePath(size, 0.5, 0);
      final bounds = path.getBounds();
      final amp = WaterGeometry.amplitude(100, 0.5);
      expect(bounds.top, greaterThanOrEqualTo(50 - amp - 0.01));
      expect(bounds.bottom, 100);
    });

    test('an empty glass has a flat, empty surface', () {
      final bounds = WaterGeometry.wavePath(const Size(100, 100), 0, 1).getBounds();
      expect(bounds.top, 100);
    });
  });

  test('Greeting follows the time of day', () {
    expect(HomeHeader.greeting(DateTime(2026, 1, 1, 8)), 'Good morning');
    expect(HomeHeader.greeting(DateTime(2026, 1, 1, 14)), 'Good afternoon');
    expect(HomeHeader.greeting(DateTime(2026, 1, 1, 20)), 'Good evening');
  });

  testWidgets('Home: header, hero, two stats, continue card and one highlight, nothing more', (tester) async {
    phoneSize(tester);
    await tester.pumpWidget(themed(home()));
    await pumpABit(tester);

    // Header row: menu, title, bell and avatar.
    expect(find.byType(BfHeaderBar), findsOneWidget);
    expect(find.text('Bolo Fluent'), findsOneWidget);
    expect(find.byTooltip('Notifications'), findsOneWidget);

    // Hero with the greeting.
    expect(find.text('Learn English\nwith AI.'), findsOneWidget);
    expect(find.textContaining('Sara'), findsOneWidget);

    // At most four blocks under the header: hero, stats, feature card, highlight card.
    expect(homeBlocks(), findsNWidgets(4));
    expect(find.byType(BfStatCard), findsNWidgets(2));
    expect(find.byType(BfFeatureCard), findsOneWidget);
    expect(find.byType(BfHighlightCard), findsOneWidget);
    expect(find.text('Level 1 · Me and my family'), findsOneWidget);

    // The plan, daily-goal ring and recent writing moved to Progress.
    expect(find.text('DAILY GOAL'), findsNothing);
    expect(find.text("Today's plan"), findsNothing);
    expect(find.text('No writing yet'), findsNothing);
  });

  testWidgets('The round arrow on the continue card opens the Learn tab', (tester) async {
    phoneSize(tester);
    var opened = 0;
    await tester.pumpWidget(themed(home(onOpenLearn: () => opened++)));
    await pumpABit(tester);

    await tester.ensureVisible(find.byTooltip('Continue'));
    await tester.pump();
    await tester.tap(find.byTooltip('Continue'));
    await pumpABit(tester);
    expect(opened, 1);
  });

  testWidgets("Today's practice card opens AI speaking", (tester) async {
    phoneSize(tester);
    var opened = 0;
    await tester.pumpWidget(themed(home(onOpenPractice: () => opened++)));
    await pumpABit(tester);

    await tester.ensureVisible(find.byTooltip('Start AI Speaking'));
    await tester.pump();
    await tester.tap(find.byTooltip('Start AI Speaking'));
    await pumpABit(tester);
    expect(opened, 1);
  });

  testWidgets('Home fits a 360 px phone with large text', (tester) async {
    phoneSize(tester, textScale: 1.3);
    await tester.pumpWidget(themed(home()));
    await pumpABit(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Home fits a 320 px phone with text scale 1.3', (tester) async {
    phoneSize(tester, textScale: 1.3);
    tester.view.physicalSize = const Size(960, 1920);       // 320 × 640 dp
    await tester.pumpWidget(themed(home()));
    await pumpABit(tester);
    expect(tester.takeException(), isNull);

    // Scroll to the end: the last card must also lay out without overflow.
    await tester.scrollUntilVisible(find.byType(BfHighlightCard), 200, scrollable: find.byType(Scrollable).first);
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
