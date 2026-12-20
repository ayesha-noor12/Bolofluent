import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/theme/app_theme.dart';
import 'package:app/core/widgets/widgets.dart';
import 'package:app/features/auth/data/auth_route.dart';
import 'package:app/features/placement/screens/placement_intro_screen.dart';
import 'package:app/features/setup/screens/daily_time_screen.dart';
import 'package:app/features/setup/screens/goal_screen.dart';

import 'fake_auth.dart';
import 'test_helpers.dart';

/// A 360 × 800 dp phone.
void usePhoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

Widget app(Widget home) => MaterialApp(theme: AppTheme.light(), home: home);

/// Fixed time instead of pumpAndSettle (the mascot may loop).
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

/// Taps a text. The setup screens use a lazy ListView: options below the visible part are not
/// "onstage" for finders yet, so scroll the list until the text is visible first.
Future<void> tapText(WidgetTester tester, String text) async {
  final target = find.text(text);
  final list = find.byType(Scrollable);
  if (target.evaluate().isEmpty && list.evaluate().isNotEmpty) {
    await tester.scrollUntilVisible(target, 100, scrollable: list.first);
  }
  await tester.ensureVisible(target);
  await tester.pump();
  await tester.tap(target);
  await settle(tester);
}

BfPillButton continueButton(WidgetTester tester) =>
    tester.widget<BfPillButton>(find.widgetWithText(BfPillButton, 'Continue'));

void main() {
  setUp(calmMotion);      // no endless animations, no TTS in tests (UI_SPEC §10)

  group('routeFor', () {
    test('no session → the logged-out screen (onboarding or Log in)', () {
      expect(routeFor(hasSession: false, profileData: {'setup_done': true}), AuthRoute.loggedOut);
    });

    test('logged in, setup not done → Setup', () {
      expect(routeFor(hasSession: true, profileData: {}), AuthRoute.setup);
      expect(routeFor(hasSession: true, profileData: {'setup_done': false}), AuthRoute.setup);
      expect(routeFor(hasSession: true, profileData: {'goal': 'travel'}), AuthRoute.setup);
    });

    test('logged in, setup done → the app', () {
      expect(routeFor(hasSession: true, profileData: {'setup_done': true}), AuthRoute.shell);
    });
  });

  testWidgets('Choosing a goal enables Continue', (tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(app(GoalScreen(auth: FakeAuth())));
    await settle(tester);

    expect(continueButton(tester).onPressed, isNull);
    await tapText(tester, 'Travel');
    expect(continueButton(tester).onPressed, isNotNull);
  });

  testWidgets('Finishing setup saves goal and daily minutes, then opens the placement',
      (tester) async {
    usePhoneSize(tester);
    final auth = FakeAuth();
    await tester.pumpWidget(app(GoalScreen(auth: auth)));
    await settle(tester);

    await tapText(tester, 'Travel');
    await tapText(tester, 'Continue');
    expect(find.byType(DailyTimeScreen), findsOneWidget);
    expect(continueButton(tester).onPressed, isNull);      // no time chosen yet

    await tapText(tester, '10 min');
    await tapText(tester, 'Continue');

    expect(auth.profileUpdates, [
      {'goal': 'travel', 'daily_minutes': 10},
    ]);
    expect(find.byType(PlacementIntroScreen), findsOneWidget);
  });
}
