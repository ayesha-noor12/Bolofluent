import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/theme/app_theme.dart';
import 'package:app/core/widgets/widgets.dart';
import 'package:app/features/shell/screens/app_shell.dart';
import 'package:app/features/shell/widgets/bf_app_drawer.dart';

import '../fake_auth.dart';
import '../test_helpers.dart';

/// A 360 × 800 dp phone.
void usePhoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

Future<void> openTab(WidgetTester tester, String label) async {
  final item = AppShell.items.firstWhere((item) => item.label == label);
  await tester.tap(find.byIcon(item.icon));
  await pumpABit(tester);
}

void main() {
  setUp(calmMotion);

  for (final label in ['Home', 'Learn', 'Practice', 'Peers', 'Progress']) {
    testWidgets('$label: ☰ is present and opens the drawer', (tester) async {
      usePhoneSize(tester);
      await tester.pumpWidget(MaterialApp(theme: AppTheme.light(), home: AppShell(auth: FakeAuth())));
      await pumpABit(tester);
      if (label != 'Home') await openTab(tester, label);

      expect(find.byTooltip('Menu'), findsOneWidget, reason: '$label has no ☰ button');
      expect(find.byType(BfAppDrawer), findsNothing);

      await tester.tap(find.byTooltip('Menu'));
      await pumpABit(tester);

      expect(find.byType(BfAppDrawer), findsOneWidget, reason: '$label: ☰ did not open the drawer');
      expect(find.byType(Drawer), findsOneWidget);
    });
  }

  testWidgets('opening a drawer item from Peers switches to the right tab and keeps the nav in sync',
      (tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light(), home: AppShell(auth: FakeAuth())));
    await pumpABit(tester);
    await openTab(tester, 'Peers');

    await tester.tap(find.byTooltip('Menu'));
    await pumpABit(tester);
    await tester.tap(find.text('Progress'));
    await pumpABit(tester);

    expect(find.byType(BfAppDrawer), findsNothing);               // closed first
    expect(tester.widget<BfFloatingNav>(find.byType(BfFloatingNav)).currentIndex, AppShell.items.indexWhere((i) => i.label == 'Progress'));
  });
}
