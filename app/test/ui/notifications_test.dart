import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/widgets/widgets.dart';
import 'package:app/features/home/home_screen.dart';
import 'package:app/features/notifications/data/notifications_repository.dart';
import 'package:app/features/notifications/screens/notifications_screen.dart';
import 'package:app/features/progress/screens/challenges_screen.dart';
import 'package:app/features/progress/screens/plan_screen.dart';

import '../fake_auth.dart';
import '../test_helpers.dart';

void main() {
  setUp(calmMotion);

  testWidgets('the bell opens Notifications, not My Plan', (tester) async {
    phoneSize(tester);
    await tester.pumpWidget(themed(HomeScreen(auth: FakeAuth())));
    await pumpABit(tester);

    await tester.tap(find.byTooltip('Notifications'));
    await pumpABit(tester);

    expect(find.byType(NotificationsScreen), findsOneWidget);
    expect(find.byType(PlanScreen), findsNothing);
  });

  testWidgets('the bell shows an unread badge from demo data', (tester) async {
    phoneSize(tester);
    await tester.pumpWidget(themed(HomeScreen(auth: FakeAuth())));
    await pumpABit(tester);

    final bell = tester.widget<BfRoundIconButton>(
        find.ancestor(of: find.byTooltip('Notifications'), matching: find.byType(BfRoundIconButton)));
    expect(bell.badge, isTrue);
  });

  testWidgets('the notifications list shows demo items and opens the related screen', (tester) async {
    phoneSize(tester);
    final repo = DemoNotificationsRepository(now: () => DateTime(2026, 1, 1, 12));
    await tester.pumpWidget(themed(NotificationsScreen(repository: repo)));
    await pumpABit(tester);

    expect(find.text('Keep your streak going!'), findsOneWidget);
    expect(find.text('New lesson unlocked'), findsOneWidget);
    expect(find.text('Writing feedback ready'), findsOneWidget);
    expect(find.text('A peer wants to practise'), findsOneWidget);

    await tester.tap(find.text('Keep your streak going!'));
    await pumpABit(tester);
    expect(find.byType(ChallengesScreen), findsOneWidget);
  });

  testWidgets('opening a notification marks it read', (tester) async {
    phoneSize(tester);
    final repo = DemoNotificationsRepository(now: () => DateTime(2026, 1, 1, 12));
    final before = repo.unreadCount;
    await tester.pumpWidget(themed(NotificationsScreen(repository: repo)));
    await pumpABit(tester);

    await tester.tap(find.text('Keep your streak going!'));
    await pumpABit(tester);

    expect(repo.unreadCount, before - 1);
  });
}
