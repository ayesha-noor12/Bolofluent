import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/widgets/widgets.dart';
import 'package:app/features/profile/data/settings_repository.dart';
import 'package:app/features/profile/screens/delete_account_screen.dart';
import 'package:app/features/profile/screens/profile_screen.dart';
import 'package:app/features/system/screens/system_states_screen.dart';
import 'fake_auth.dart';
import 'test_helpers.dart';

FakeAuth _auth() => FakeAuth(profile: {
      'full_name': 'Moona Q',
      'email': 'moona@example.com',
      'goal': 'job',
      'daily_minutes': 10,
      'placement_band': 'B1',
    });

Widget _profile(FakeAuth auth, {bool developer = true, Future<Map<String, dynamic>> Function()? health}) => themed(ProfileScreen(
      auth: auth,
      settings: DemoSettingsRepository(delay: Duration.zero),
      healthCheck: health ?? () async => {'status': 'ok', 'database': 'ok'},
      showDeveloper: developer,
    ));

void main() {
  setUp(calmMotion);

  group('Profile helpers', () {
    test('reminder hour labels', () {
      expect(AppSettings.hourLabel(0), '12:00 AM');
      expect(AppSettings.hourLabel(9), '9:00 AM');
      expect(AppSettings.hourLabel(12), '12:00 PM');
      expect(AppSettings.hourLabel(19), '7:00 PM');
    });

    test('deleting needs the exact word', () {
      expect(DeleteAccountScreen.confirms('DELETE'), isTrue);
      expect(DeleteAccountScreen.confirms(' delete '), isTrue);
      expect(DeleteAccountScreen.confirms('DELET'), isFalse);
      expect(DeleteAccountScreen.confirms(''), isFalse);
    });

    test('settings copyWith keeps the other values', () {
      const s = AppSettings();
      final changed = s.copyWith(sounds: false);
      expect(changed.sounds, isFalse);
      expect(changed.reminders, s.reminders);
      expect(changed.reminderHour, s.reminderHour);
    });
  });

  group('Profile screens', () {
    testWidgets('shows the learner, their goal and daily time', (tester) async {
      phoneSize(tester);
      await tester.pumpWidget(_profile(_auth()));
      await pumpABit(tester);
      expect(find.text('Moona Q'), findsOneWidget);
      expect(find.text('moona@example.com'), findsOneWidget);
      expect(find.text('Job & interviews'), findsOneWidget);
      expect(find.text('10 min a day'), findsOneWidget);
      expect(find.text('Daily reminder'), findsOneWidget);
    });

    testWidgets('changing the goal saves it to the profile', (tester) async {
      phoneSize(tester);
      final auth = _auth();
      await tester.pumpWidget(_profile(auth));
      await pumpABit(tester);
      await tapOn(tester, 'Goal');
      expect(find.text('Your goal'), findsOneWidget);
      await tester.tap(find.text('Travel'));
      await pumpABit(tester);
      expect(auth.profileUpdates.last, {'goal': 'travel'});
      expect(find.text('Travel'), findsOneWidget);
    });

    testWidgets('log out asks first, then signs out', (tester) async {
      phoneSize(tester);
      final auth = _auth();
      await tester.pumpWidget(_profile(auth));
      await pumpABit(tester);
      await tapOn(tester, 'Log out');
      expect(find.text('Log out?'), findsOneWidget);
      await tester.tap(find.text('Log out').last);
      await pumpABit(tester);
      expect(auth.calls, contains('signOut'));
    });

    testWidgets('developer section: server health ok and failing', (tester) async {
      phoneSize(tester);
      await tester.pumpWidget(_profile(_auth()));
      await pumpABit(tester);
      await tapOn(tester, 'Check server health');
      expect(find.text('Server is reachable'), findsOneWidget);

      await tester.pumpWidget(_profile(_auth(), health: () async => throw StateError('down')));
      await pumpABit(tester);
      await tapOn(tester, 'Check server health');
      expect(find.text('Server problem'), findsOneWidget);
    });

    testWidgets('release builds hide the developer section', (tester) async {
      phoneSize(tester);
      await tester.pumpWidget(_profile(_auth(), developer: false));
      await pumpABit(tester);
      await tester.scrollUntilVisible(find.textContaining('version'), 200, scrollable: find.byType(Scrollable).first);
      expect(find.text('Developer'), findsNothing);
      expect(find.text('Check server health'), findsNothing);
    });

    testWidgets('delete account: the button waits for DELETE, then the request is confirmed', (tester) async {
      phoneSize(tester);
      final settings = DemoSettingsRepository(delay: Duration.zero);
      final auth = _auth();
      await tester.pumpWidget(themed(DeleteAccountScreen(auth: auth, settings: settings)));
      await pumpABit(tester);
      await tapOn(tester, 'Request deletion');
      expect(settings.deletionRequested, isFalse);

      await tester.enterText(find.byType(TextField), 'delete');
      await pumpABit(tester);
      await tapOn(tester, 'Request deletion');
      await pumpABit(tester);
      expect(settings.deletionRequested, isTrue);
      expect(find.text('Request received'), findsOneWidget);
      await tester.tap(find.text('Log out'));
      await pumpABit(tester);
      expect(auth.calls, contains('signOut'));
    });

    testWidgets('system states gallery opens each state', (tester) async {
      phoneSize(tester);
      await tester.pumpWidget(themed(const SystemStatesScreen()));
      await pumpABit(tester);
      final states = {
        'No internet': 'You are offline',
        'Session expired': 'Please log in again',
        'Microphone denied': 'Microphone is off',
        'Update required': 'Time to update',
      };
      for (final e in states.entries) {
        await tester.tap(find.text(e.key));
        await pumpABit(tester);
        expect(find.text(e.value), findsOneWidget);
        await tester.tap(find.byType(BfBackButton));
        await pumpABit(tester);
      }
    });
  });
}
