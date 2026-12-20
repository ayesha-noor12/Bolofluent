import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/features/home/home_screen.dart';
import 'package:app/features/profile/screens/help_screen.dart';
import 'package:app/features/shell/widgets/bf_app_drawer.dart';

import '../fake_auth.dart';
import '../test_helpers.dart';

void main() {
  setUp(calmMotion);

  testWidgets('drawer "Help" opens HelpScreen with the FAQ items', (tester) async {
    phoneSize(tester);
    await tester.pumpWidget(themed(HomeScreen(auth: FakeAuth())));
    await pumpABit(tester);

    await tester.tap(find.byTooltip('Menu'));
    await pumpABit(tester);
    await tester.scrollUntilVisible(find.text('Help'), 120, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Help'), warnIfMissed: false);
    await pumpABit(tester);

    expect(find.byType(HelpScreen), findsOneWidget);
    expect(find.byType(BfAppDrawer), findsNothing);
    for (final (question, _) in HelpScreen.faq) {
      expect(find.text(question), findsOneWidget, reason: question);
    }
    expect(find.text(HelpScreen.supportEmail), findsOneWidget);
  });
}
