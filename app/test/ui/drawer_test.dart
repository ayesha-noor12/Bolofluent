import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/features/home/home_screen.dart';
import 'package:app/features/placement/screens/placement_intro_screen.dart';
import 'package:app/features/profile/screens/profile_screen.dart';
import 'package:app/features/progress/screens/challenges_screen.dart';
import 'package:app/features/progress/screens/plan_screen.dart';
import 'package:app/features/shell/shell_scope.dart';
import 'package:app/features/shell/widgets/bf_app_drawer.dart';
import 'package:app/features/writing/writing_start_screen.dart';

import '../fake_auth.dart';
import '../test_helpers.dart';

Future<void> openDrawer(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Menu'));
  await pumpABit(tester);
}

void main() {
  setUp(calmMotion);

  testWidgets('tapping ☰ opens the drawer, with the logo (fallback text) in the header', (tester) async {
    phoneSize(tester);
    await tester.pumpWidget(themed(HomeScreen(auth: FakeAuth())));
    await pumpABit(tester);

    // The logo shows as the Home header's title; no asset is bundled in tests, so the
    // text fallback renders — this is also where "Bolo Fluent" used to be a plain title.
    expect(find.text('Bolo Fluent'), findsOneWidget);
    expect(find.byType(BfAppDrawer), findsNothing);

    await openDrawer(tester);

    expect(find.byType(BfAppDrawer), findsOneWidget);
    expect(find.byType(Drawer), findsOneWidget);
  });

  testWidgets('My Plan opens the plan screen', (tester) async {
    phoneSize(tester);
    await tester.pumpWidget(themed(HomeScreen(auth: FakeAuth())));
    await pumpABit(tester);
    await openDrawer(tester);

    await tester.tap(find.text('My Plan'));
    await pumpABit(tester);

    expect(find.byType(PlanScreen), findsOneWidget);
    expect(find.byType(BfAppDrawer), findsNothing);   // the drawer closed first
  });

  testWidgets('Practice Writing opens the writing start screen', (tester) async {
    phoneSize(tester);
    await tester.pumpWidget(themed(HomeScreen(auth: FakeAuth())));
    await pumpABit(tester);
    await openDrawer(tester);

    await tester.tap(find.text('Practice Writing'));
    await pumpABit(tester);

    expect(find.byType(WritingStartScreen), findsOneWidget);
  });

  testWidgets('Challenges & Streaks opens the challenges screen', (tester) async {
    phoneSize(tester);
    await tester.pumpWidget(themed(HomeScreen(auth: FakeAuth())));
    await pumpABit(tester);
    await openDrawer(tester);

    await tester.tap(find.text('Challenges & Streaks'));
    await pumpABit(tester);

    expect(find.byType(ChallengesScreen), findsOneWidget);
  });

  testWidgets('Retake Placement Test opens the placement intro screen', (tester) async {
    phoneSize(tester);
    await tester.pumpWidget(themed(HomeScreen(auth: FakeAuth())));
    await pumpABit(tester);
    await openDrawer(tester);

    await tester.scrollUntilVisible(find.text('Retake Placement Test'), 100, scrollable: find.byType(Scrollable).first);
    await tester.pump();
    await tester.tap(find.text('Retake Placement Test'), warnIfMissed: false);
    await pumpABit(tester);

    expect(find.byType(PlacementIntroScreen), findsOneWidget);
  });

  testWidgets('Profile & Settings opens the profile screen', (tester) async {
    phoneSize(tester);
    await tester.pumpWidget(themed(HomeScreen(auth: FakeAuth())));
    await pumpABit(tester);
    await openDrawer(tester);

    await tester.scrollUntilVisible(find.text('Profile & Settings'), 100, scrollable: find.byType(Scrollable).first);
    await tester.pump();
    await tester.tap(find.text('Profile & Settings'), warnIfMissed: false);
    await pumpABit(tester);

    expect(find.byType(ProfileScreen), findsOneWidget);
  });

  testWidgets('Peer Practice switches to the Peers tab (bottom nav stays in sync)', (tester) async {
    phoneSize(tester);
    var openedTab = -1;
    await tester.pumpWidget(themed(ShellScope(
      openTab: (i) => openedTab = i,
      child: HomeScreen(auth: FakeAuth()),
    )));
    await pumpABit(tester);
    await openDrawer(tester);

    await tester.tap(find.text('Peer Practice'));
    await pumpABit(tester);

    expect(openedTab, ShellScope.peers);
  });

  testWidgets('Log out asks for confirmation, then signs out', (tester) async {
    phoneSize(tester);
    final auth = FakeAuth();
    await tester.pumpWidget(themed(HomeScreen(auth: auth)));
    await pumpABit(tester);
    await openDrawer(tester);

    await tester.tap(find.text('Log out'));
    await pumpABit(tester);
    expect(auth.calls, isEmpty);               // not yet — the dialog is still open
    expect(find.text('Log out?'), findsOneWidget);

    await tester.tap(find.text('Log out').last);   // confirm
    await pumpABit(tester);

    expect(auth.calls, contains('signOut'));
  });
}
