import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/theme/app_theme.dart';
import 'package:app/features/shell/screens/app_shell.dart';
import 'package:app/core/widgets/widgets.dart';
import 'test_helpers.dart';

/// A simple tab with a counter, to prove the tab's state survives switching.
class _FakeTab extends StatefulWidget {
  const _FakeTab(this.name);
  final String name;

  @override
  State<_FakeTab> createState() => _FakeTabState();
}

class _FakeTabState extends State<_FakeTab> {
  int _count = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('${widget.name} tab'),
          Text('count $_count'),
          TextButton(onPressed: () => setState(() => _count++), child: Text('add ${widget.name}')),
        ]),
      ),
    );
  }
}

Widget shellApp() => MaterialApp(
      theme: AppTheme.light(),
      home: AppShell(tabBuilders: [
        for (final item in AppShell.items) (_) => _FakeTab(item.label),
      ]),
    );

/// A 360 × 800 dp phone.
void usePhoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

/// Fixed time instead of pumpAndSettle.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

Future<void> openTab(WidgetTester tester, String label) async {
  final item = AppShell.items.firstWhere((item) => item.label == label);
  await tester.tap(find.byIcon(item.icon));
  await settle(tester);
}

void main() {
  setUp(calmMotion);      // no endless animations, no TTS in tests (UI_SPEC §10)

  testWidgets('The shell shows 5 nav items and starts on Home', (tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(shellApp());
    await settle(tester);

    final navIcons = find.descendant(of: find.byType(BfFloatingNav), matching: find.byType(Icon));
    expect(navIcons, findsNWidgets(5));
    expect(find.text('Home tab'), findsOneWidget);
    // Round buttons, no visible labels: each tab names itself in a tooltip instead.
    expect(find.text('Home'), findsNothing);
    for (final item in AppShell.items) {
      expect(find.byTooltip(item.label), findsOneWidget);
    }
  });

  testWidgets('The dark nav pill floats above the page and fits a 320 px phone', (tester) async {
    tester.view.physicalSize = const Size(960, 1920);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(shellApp());
    await settle(tester);

    expect(tester.getSize(find.byType(BfFloatingNav)).height, BfFloatingNav.height);
    expect(tester.getBottomLeft(find.byType(BfFloatingNav)).dy, lessThan(640));   // not glued to the edge
    expect(tester.takeException(), isNull);
  });

  testWidgets('Tapping each nav item shows its tab', (tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(shellApp());
    await settle(tester);

    for (final item in AppShell.items) {
      await openTab(tester, item.label);
      expect(find.text('${item.label} tab'), findsOneWidget);
      // Only one tab is visible at a time (the others are offstage).
      expect(find.textContaining(' tab'), findsOneWidget);
    }
  });

  testWidgets('Android back on another tab returns to Home', (tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(shellApp());
    await settle(tester);

    await openTab(tester, 'Learn');
    expect(find.text('Learn tab'), findsOneWidget);

    await tester.binding.handlePopRoute();             // the system Back button
    await settle(tester);
    expect(find.text('Home tab'), findsOneWidget);
    expect(find.text('Learn tab'), findsNothing);
  });

  testWidgets('A tab keeps its state when switching tabs', (tester) async {
    usePhoneSize(tester);
    await tester.pumpWidget(shellApp());
    await settle(tester);

    await tester.tap(find.text('add Home'));
    await tester.tap(find.text('add Home'));
    await tester.pump();
    expect(find.text('count 2'), findsOneWidget);

    await openTab(tester, 'Practice');
    expect(find.text('count 0'), findsOneWidget);       // Practice has its own counter

    await openTab(tester, 'Home');
    expect(find.text('count 2'), findsOneWidget);       // Home was not rebuilt from scratch
  });
}
