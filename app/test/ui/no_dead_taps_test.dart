import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/widgets/widgets.dart';
import 'package:app/features/home/home_screen.dart';
import 'package:app/features/learning/screens/journey_screen.dart';
import 'package:app/features/peers/screens/peers_screen.dart';
import 'package:app/features/practice/screens/practice_hub_screen.dart';
import 'package:app/features/profile/screens/profile_screen.dart';
import 'package:app/features/progress/screens/achievements_screen.dart';
import 'package:app/features/progress/screens/certificates_screen.dart';
import 'package:app/features/progress/screens/challenges_screen.dart';
import 'package:app/features/progress/screens/leaderboard_screen.dart';
import 'package:app/features/progress/screens/plan_screen.dart';
import 'package:app/features/progress/screens/progress_screen.dart';
import 'package:app/features/progress/screens/weaknesses_screen.dart';
import 'package:app/features/shell/widgets/bf_app_drawer.dart';

import '../fake_auth.dart';
import '../test_helpers.dart';

/// Taps [text] (or [icon], [tooltip]) and checks it changed the screen (pushed something, or
/// opened the drawer) without throwing — a dead tap does neither.
Future<void> tapAndExpectSomethingHappened(WidgetTester tester, {String? text, IconData? icon, String? tooltip}) async {
  final before = tester.allWidgets.length;
  final finder = text != null
      ? find.text(text).first
      : (icon != null ? find.byIcon(icon).first : find.byTooltip(tooltip!));
  if (finder.evaluate().isNotEmpty) {
    try {
      await tester.ensureVisible(finder);
    } catch (_) {
      // Already visible, or nothing to scroll — tap where it is.
    }
  }
  await tester.pump();
  await tester.tap(finder, warnIfMissed: false);
  await pumpABit(tester);

  expect(tester.takeException(), isNull, reason: 'tapping "$text$icon$tooltip" threw');
  expect(tester.allWidgets.length, isNot(before), reason: '"$text$icon$tooltip" did nothing');
}

void main() {
  setUp(calmMotion);

  testWidgets('Home: every card and icon opens something real', (tester) async {
    phoneSize(tester);
    await tester.pumpWidget(themed(HomeScreen(auth: FakeAuth())));
    await pumpABit(tester);

    await tapAndExpectSomethingHappened(tester, tooltip: 'Menu');
    expect(find.byType(BfAppDrawer), findsOneWidget);
    tester.state<ScaffoldState>(find.byType(Scaffold).first).closeDrawer();
    await pumpABit(tester);

    await tapAndExpectSomethingHappened(tester, icon: Icons.menu_book_rounded);   // the continue card
    await tester.pageBack();
    await pumpABit(tester);

    await tapAndExpectSomethingHappened(tester, text: 'Talk your way to fluency');
    await tester.pageBack();
    await pumpABit(tester);
  });

  testWidgets('Practice hub: all three cards open something real', (tester) async {
    phoneSize(tester);
    await tester.pumpWidget(themed(PracticeHubScreen(auth: FakeAuth())));
    await pumpABit(tester);

    for (final label in ['Talk your way to fluency', 'Writing practice', 'Pronunciation coach']) {
      await tapAndExpectSomethingHappened(tester, text: label);
      await tester.pageBack();
      await pumpABit(tester);
      await pumpABit(tester);
    }
  });

  testWidgets('Peers: Find a partner starts matching', (tester) async {
    phoneSize(tester);
    await tester.pumpWidget(themed(PeersScreen(auth: FakeAuth())));
    await pumpABit(tester);

    await tapAndExpectSomethingHappened(tester, text: 'Find a partner');
    await tester.pageBack();
    await pumpABit(tester);
  });

  final shortcuts = <String, Type>{
    'Weak points': WeaknessesScreen,
    'My plan': PlanScreen,
    'Achievements': AchievementsScreen,
    'Challenges': ChallengesScreen,
    'Leaderboard': LeaderboardScreen,
    'Certificates': CertificatesScreen,
  };
  for (final entry in shortcuts.entries) {
    testWidgets('Progress shortcut "${entry.key}" opens ${entry.value}', (tester) async {
      tester.view.physicalSize = const Size(400, 2400);   // tall enough: nothing to scroll to
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(themed(ProgressScreen(auth: FakeAuth())));
      await pumpABit(tester);

      await tester.scrollUntilVisible(find.text(entry.key), 200, scrollable: find.byType(Scrollable).first);
      final card = find.ancestor(of: find.text(entry.key), matching: find.byType(BfCard));
      await tester.tap(card, warnIfMissed: false);
      await pumpABit(tester);
      expect(tester.takeException(), isNull);
      expect(find.byWidgetPredicate((w) => w.runtimeType == entry.value), findsOneWidget,
          reason: '"${entry.key}" did not open ${entry.value}');
    });
  }

  testWidgets('Learn (Journey tab): the current level opens', (tester) async {
    phoneSize(tester);
    await tester.pumpWidget(themed(JourneyScreen(isTab: true, auth: FakeAuth())));
    await pumpABit(tester);

    final before = tester.allWidgets.length;
    await tester.tap(find.byTooltip('My words'));
    await pumpABit(tester);
    expect(tester.takeException(), isNull);
    expect(tester.allWidgets.length, isNot(before), reason: '"My words" did nothing');
    await tester.pageBack();
    await pumpABit(tester);
  });

  for (final label in ['Certificates', 'Privacy', 'Blocked users']) {
    testWidgets('Profile row "$label" opens its screen', (tester) async {
      phoneSize(tester);
      await tester.pumpWidget(themed(ProfileScreen(auth: FakeAuth())));
      await pumpABit(tester);

      final before = tester.allWidgets.length;
      await tester.scrollUntilVisible(find.text(label), 150, scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text(label), warnIfMissed: false);
      await pumpABit(tester);
      expect(tester.takeException(), isNull);
      expect(tester.allWidgets.length, isNot(before), reason: '"$label" did nothing');
    });
  }

  testWidgets('every drawer item opens a real screen or Coming soon, never nothing', (tester) async {
    phoneSize(tester);
    await tester.pumpWidget(themed(HomeScreen(auth: FakeAuth())));
    await pumpABit(tester);

    for (final label in [
      'My Plan',
      'Practice Writing',
      'Pronunciation',
      'Talk with AI Partner',
      'Challenges & Streaks',
      'Retake Placement Test',
      'Profile & Settings',
      'Help',
    ]) {
      await tester.tap(find.byTooltip('Menu'));
      await pumpABit(tester);
      await tester.scrollUntilVisible(find.text(label), 120, scrollable: find.byType(Scrollable).first);
      await tester.pump();
      await tester.tap(find.text(label), warnIfMissed: false);
      await pumpABit(tester);

      expect(tester.takeException(), isNull, reason: '"$label" threw');
      expect(find.byType(BfAppDrawer), findsNothing, reason: '"$label" left the drawer open');
      expect(find.byType(HomeScreen), findsNothing, reason: '"$label" did nothing');

      Navigator.of(tester.element(find.byType(Scaffold).first)).popUntil((r) => r.isFirst);
      await pumpABit(tester);
    }
  });
}
