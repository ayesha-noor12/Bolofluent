import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/theme/app_theme.dart';
import 'package:app/core/widgets/widgets.dart';
import 'test_helpers.dart';

/// Wraps a widget in the real app theme, so the theme itself is also exercised.
Widget _app(Widget child) => MaterialApp(theme: AppTheme.light(), home: Scaffold(body: child));

void main() {
  setUp(calmMotion);      // no endless animations, no TTS in tests (UI_SPEC §10)

  group('BfPillButton', () {
    testWidgets('calls onPressed; a disabled one does not', (tester) async {
      var taps = 0;
      await tester.pumpWidget(_app(Column(children: [
        BfPillButton(label: 'Go', onPressed: () => taps++),
        const BfPillButton(label: 'Off', onPressed: null),
      ])));
      await tester.tap(find.text('Go'));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.text('Off'), warnIfMissed: false);
      await tester.pump();
      expect(taps, 1);
    });

    testWidgets('a loading button ignores taps', (tester) async {
      var taps = 0;
      await tester.pumpWidget(_app(
        BfPillButton(label: 'Save', loading: true, onPressed: () => taps++),
      ));
      await tester.tap(find.byType(BfPillButton));
      await tester.pump(const Duration(milliseconds: 200));   // dots loop: no pumpAndSettle
      expect(taps, 0);
      expect(find.text('Save'), findsNothing);                // dots replace the label
    });

    testWidgets('every variant renders as a 60 px pill', (tester) async {
      await tester.pumpWidget(_app(SingleChildScrollView(
        child: Column(children: [
          for (final variant in BfPillVariant.values)
            BfPillButton(label: variant.name, variant: variant, onPressed: () {}),
        ]),
      )));
      expect(find.byType(BfPillButton), findsNWidgets(BfPillVariant.values.length));
      for (final variant in BfPillVariant.values) {
        expect(tester.getSize(find.byType(BfPillButton).at(variant.index)).height,
            greaterThanOrEqualTo(BfPillButton.height));
      }
    });
  });

  group('BfOptionPill', () {
    Future<void> pumpOption(WidgetTester tester, BfOptionState state, {VoidCallback? onTap}) =>
        tester.pumpWidget(_app(Center(child: BfOptionPill(label: 'apple', state: state, onTap: onTap))));

    testWidgets('idle and selected show the word only; a tap is reported', (tester) async {
      var taps = 0;
      await pumpOption(tester, BfOptionState.idle, onTap: () => taps++);
      expect(find.text('apple'), findsOneWidget);
      expect(find.byType(Icon), findsNothing);
      await tester.tap(find.text('apple'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(taps, 1);

      await pumpOption(tester, BfOptionState.selected);
      expect(find.byType(Icon), findsNothing);
      expect(tester.getSize(find.byType(BfOptionPill)).height, greaterThanOrEqualTo(BfOptionPill.height));
    });

    testWidgets('correct and wrong add an icon and a word, never colour alone', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpOption(tester, BfOptionState.correct);
      expect(find.byIcon(Icons.check_circle_outline_rounded), findsOneWidget);
      expect(find.bySemanticsLabel('apple, correct'), findsOneWidget);

      await pumpOption(tester, BfOptionState.wrong);
      expect(find.byIcon(Icons.cancel_outlined), findsOneWidget);
      expect(find.bySemanticsLabel('apple, wrong'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('the grid is 2 × 2 on a phone and one column on a tiny screen', (tester) async {
      Widget grid() => _app(SingleChildScrollView(
            child: BfOptionGrid(children: [
              for (final w in const ['a', 'b', 'c', 'd']) BfOptionPill(label: w, state: BfOptionState.idle, onTap: () {}),
            ]),
          ));
      phoneSize(tester);
      await tester.pumpWidget(grid());
      expect(tester.getTopLeft(find.text('a')).dy, closeTo(tester.getTopLeft(find.text('b')).dy, 1));

      tester.view.physicalSize = const Size(270 * 3, 2400);           // 270 dp wide
      await tester.pumpWidget(grid());
      expect(tester.getTopLeft(find.text('b')).dy, greaterThan(tester.getTopLeft(find.text('a')).dy));
      expect(tester.takeException(), isNull);
    });
  });

  group('BfFloatingNav', () {
    const items = [
      NavItem(icon: Icons.home_outlined, label: 'Home'),
      NavItem(icon: Icons.school_outlined, label: 'Learn'),
      NavItem(icon: Icons.insights_rounded, label: 'Progress'),
    ];

    testWidgets('tapping a round button switches the tab; labels are tooltips, not text', (tester) async {
      var current = 0;
      await tester.pumpWidget(_app(StatefulBuilder(
        builder: (context, setState) => Align(
          alignment: Alignment.bottomCenter,
          child: BfFloatingNav(items: items, currentIndex: current, onSelected: (i) => setState(() => current = i)),
        ),
      )));
      expect(find.text('Learn'), findsNothing);                // no visible labels
      await tester.tap(find.byTooltip('Learn'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(current, 1);
      await tester.tap(find.byTooltip('Progress'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(current, 2);
      expect(tester.getSize(find.byType(BfFloatingNav)).height, BfFloatingNav.height);
    });

    testWidgets('five tabs fit a 320 px phone', (tester) async {
      tester.view.physicalSize = const Size(960, 2400);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_app(Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: const EdgeInsets.all(BfFloatingNav.margin),
          child: BfFloatingNav(items: [...items, ...items.take(2)], currentIndex: 0, onSelected: (_) {}),
        ),
      )));
      expect(tester.takeException(), isNull);
    });
  });

  group('BfTextField', () {
    testWidgets('password can be shown and hidden', (tester) async {
      await tester.pumpWidget(_app(const BfTextField(label: 'Password', isPassword: true)));
      bool hidden() => tester.widget<TextField>(find.byType(TextField)).obscureText;

      expect(hidden(), isTrue);
      await tester.tap(find.byTooltip('Show password'));
      await tester.pump();
      expect(hidden(), isFalse);
    });

    testWidgets('uses the given focusNode', (tester) async {
      final focus = FocusNode();
      addTearDown(focus.dispose);
      await tester.pumpWidget(_app(BfTextField(label: 'Email', focusNode: focus)));

      expect(focus.hasFocus, isFalse);
      await tester.tap(find.byType(TextField));
      await tester.pump();
      expect(focus.hasFocus, isTrue);
    });
  });

  group('BfCodeInput', () {
    testWidgets('calls onCompleted once, after the 6th digit', (tester) async {
      final completed = <String>[];
      await tester.pumpWidget(_app(BfCodeInput(onCompleted: completed.add)));

      // Type one digit after another, like on the keyboard.
      var typed = '';
      for (final digit in '12345'.split('')) {
        typed += digit;
        await tester.enterText(find.byType(TextField), typed);
        await tester.pump();
      }
      expect(completed, isEmpty);                              // 5 digits: not yet

      await tester.enterText(find.byType(TextField), '123456');
      await tester.pump();
      expect(completed, ['123456']);
    });

    testWidgets('pasting 6 digits fills all boxes', (tester) async {
      final completed = <String>[];
      await tester.pumpWidget(_app(BfCodeInput(onCompleted: completed.add)));

      await tester.enterText(find.byType(TextField), '654321');   // one paste
      await tester.pump();

      for (final digit in '654321'.split('')) {
        expect(find.text(digit), findsOneWidget);              // each digit in its own box
      }
      expect(completed, ['654321']);
    });

    testWidgets('shows the error text', (tester) async {
      await tester.pumpWidget(_app(BfCodeInput(
        onCompleted: (_) {},
        hasError: true,
        errorText: 'That code is not right.',
      )));
      expect(find.text('That code is not right.'), findsOneWidget);
    });
  });

  testWidgets('BfProgressRing renders its label and caption', (tester) async {
    await tester.pumpWidget(_app(const Center(
      child: BfProgressRing(value: 0.7, label: '7/10', caption: 'minutes'),
    )));
    await tester.pump(const Duration(milliseconds: 500));     // let the sweep finish

    expect(find.byType(BfProgressRing), findsOneWidget);
    expect(find.text('7/10'), findsOneWidget);
    expect(find.text('minutes'), findsOneWidget);
  });

  testWidgets('Every page sits on the lavender background', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(
        body: Column(children: [
          const BfTextField(label: 'Email'),
          const BfProgressBar(value: 0.5),
          BfPillButton(label: 'Start', onPressed: () {}),
        ]),
      ),
    ));

    // The theme's page transitions wrap each route in the background; the Scaffold is see-through.
    expect(find.byType(BfBackground), findsOneWidget);
    expect(find.text('Start'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
  });

  testWidgets('Header bar: round back button, title, bell and avatar', (tester) async {
    var bell = 0;
    await tester.pumpWidget(_app(BfHeaderBar(
      title: 'Bolo Fluent',
      leading: BfHeaderLeading.menu,
      onLeading: () {},
      onBell: () => bell++,
      avatarName: 'Sara Malik',
    )));
    expect(find.text('Bolo Fluent'), findsOneWidget);
    expect(find.byTooltip('Menu'), findsOneWidget);
    await tester.tap(find.byTooltip('Notifications'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(bell, 1);
    expect(find.byType(BfAvatar), findsOneWidget);
  });

  testWidgets('Empty and error states show the mascot', (tester) async {
    await tester.pumpWidget(_app(const BfEmptyState(title: 'Nothing yet', message: 'Write something.')));
    expect(find.byType(BfMascot), findsOneWidget);

    await tester.pumpWidget(_app(BfErrorState(message: 'Offline', onRetry: () {})));
    expect(find.text('Try again'), findsOneWidget);
    expect(find.byType(BfMascot), findsOneWidget);
  });
}
