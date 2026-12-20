import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/theme/app_theme.dart';
import 'package:app/core/widgets/widgets.dart';
import 'package:app/features/learning/widgets/journey_header.dart';
import 'package:app/features/learning/widgets/journey_map.dart';
import 'package:app/features/shell/screens/app_shell.dart';

import '../fake_auth.dart';
import '../test_helpers.dart';

void main() {
  setUp(calmMotion);

  testWidgets('on 412×915 the floating card sits ≥16 px above the nav bar, with room to scroll past it',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(theme: AppTheme.light(), home: AppShell(auth: FakeAuth())));
    await pumpABit(tester);
    final learn = AppShell.items.firstWhere((item) => item.label == 'Learn');
    await tester.tap(find.byIcon(learn.icon));
    await pumpABit(tester);

    final card = find.byType(JourneyHeader).last;           // the floating one (bottom), not the top header
    final cardBottom = tester.getBottomLeft(card).dy;
    final navTop = tester.getTopLeft(find.byType(BfFloatingNav)).dy;

    expect(navTop - cardBottom, greaterThanOrEqualTo(16 - 0.5));

    // The scrollable map reserves at least the card's own height plus that gap at its bottom,
    // so the last level/lesson item can scroll fully into view above the card.
    final cardHeight = tester.getSize(card).height;
    final gap = navTop - cardBottom;
    final map = tester.widget<JourneyMap>(find.byType(JourneyMap));
    expect(map.bottomClearance, greaterThanOrEqualTo(cardHeight + gap - 0.5));
  });
}
