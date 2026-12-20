import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/theme/app_theme.dart';
import 'package:app/core/widgets/widgets.dart';
import 'package:app/features/learning/screens/journey_screen.dart';
import 'package:app/features/shell/widgets/bf_app_drawer.dart';

import '../fake_auth.dart';
import '../test_helpers.dart';

void setPhysicalSize(WidgetTester tester, double width, double height) {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  setUp(calmMotion);

  testWidgets('Learn tab shows ☰, logo, bell and avatar; ☰ opens the drawer', (tester) async {
    setPhysicalSize(tester, 412, 915);
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light(), home: JourneyScreen(isTab: true, auth: FakeAuth())));
    await pumpABit(tester);

    expect(find.byTooltip('Menu'), findsOneWidget);
    expect(find.byType(BfLogo), findsOneWidget);
    expect(find.byTooltip('Notifications'), findsOneWidget);
    expect(find.byTooltip('Profile'), findsOneWidget);
    expect(find.byType(BfAppDrawer), findsNothing);

    await tester.tap(find.byTooltip('Menu'));
    await pumpABit(tester);

    expect(find.byType(BfAppDrawer), findsOneWidget);
    expect(find.byType(Drawer), findsOneWidget);
  });

  testWidgets('the header logo is at least 40 px tall on a 412 px wide screen, no overflow', (tester) async {
    setPhysicalSize(tester, 412, 915);
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light(), home: JourneyScreen(isTab: true, auth: FakeAuth())));
    await pumpABit(tester);

    expect(tester.takeException(), isNull);
    final size = tester.getSize(find.byType(BfLogo));
    expect(size.height, greaterThanOrEqualTo(40));
  });

  testWidgets('the header logo is at least 34 px tall on a 320 px wide screen, no overflow', (tester) async {
    setPhysicalSize(tester, 320, 690);
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light(), home: JourneyScreen(isTab: true, auth: FakeAuth())));
    await pumpABit(tester);

    expect(tester.takeException(), isNull);
    final size = tester.getSize(find.byType(BfLogo));
    expect(size.height, greaterThanOrEqualTo(34));
  });
}
