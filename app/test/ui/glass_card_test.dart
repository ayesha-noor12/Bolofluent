import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/theme/app_colors.dart';
import 'package:app/core/widgets/widgets.dart';

import '../test_helpers.dart';

Widget _card(BfGlassCard card) => themed(Scaffold(body: Center(child: card)));

void main() {
  setUp(calmMotion);

  testWidgets('Normal glass card blurs the page behind it and shows its content', (tester) async {
    await tester.pumpWidget(_card(const BfGlassCard(child: Text('Frosted'))));
    await tester.pump();

    expect(find.text('Frosted'), findsOneWidget);
    expect(find.descendant(of: find.byType(BfGlassCard), matching: find.byType(BackdropFilter)), findsOneWidget);
    expect(find.descendant(of: find.byType(BfGlassCard), matching: find.byType(ClipRRect)), findsWidgets);
    expect(find.descendant(of: find.byType(BfGlassCard), matching: find.byType(RepaintBoundary)), findsWidgets);
  });

  testWidgets('Strong (auth) glass card blurs more and uses the strong fill, and still shows content',
      (tester) async {
    await tester.pumpWidget(_card(const BfGlassCard(strong: true, child: Text('Form card'))));
    await tester.pump();

    expect(find.text('Form card'), findsOneWidget);
    expect(find.descendant(of: find.byType(BfGlassCard), matching: find.byType(BackdropFilter)), findsOneWidget);
    final decorated = tester.widgetList<DecoratedBox>(
        find.descendant(of: find.byType(BfGlassCard), matching: find.byType(DecoratedBox)));
    expect(decorated.map((d) => (d.decoration as BoxDecoration).color), contains(AppColors.glassFillStrong));
  });

  testWidgets('Lite glass card has no blur, a stronger white fill, and still shows its content', (tester) async {
    await tester.pumpWidget(_card(const BfGlassCard(lite: true, child: Text('List card'))));
    await tester.pump();

    expect(find.text('List card'), findsOneWidget);
    expect(find.descendant(of: find.byType(BfGlassCard), matching: find.byType(BackdropFilter)), findsNothing);
    final decorated = tester.widgetList<DecoratedBox>(
        find.descendant(of: find.byType(BfGlassCard), matching: find.byType(DecoratedBox)));
    expect(decorated.map((d) => (d.decoration as BoxDecoration).color), contains(AppColors.glassFillLite));
  });

  testWidgets('A custom shadow overrides the default glass shadow', (tester) async {
    const myShadow = [BoxShadow(color: Color(0x1F7C5CFC), blurRadius: 30, offset: Offset(0, 12))];
    await tester.pumpWidget(_card(const BfGlassCard(shadow: myShadow, child: Text('Shadow'))));
    await tester.pump();

    final outer = tester.widget<DecoratedBox>(
        find.descendant(of: find.byType(BfGlassCard), matching: find.byType(DecoratedBox)).first);
    expect((outer.decoration as BoxDecoration).boxShadow, myShadow);
  });
}
