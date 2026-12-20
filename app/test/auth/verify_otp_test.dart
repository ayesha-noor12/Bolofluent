import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/widgets/widgets.dart';
import 'package:app/features/auth/data/auth_service.dart';
import 'package:app/features/auth/screens/verify_code_screen.dart';
import 'package:app/features/auth/widgets/auth_kit.dart';
import 'package:app/features/auth/widgets/resend_code_button.dart';

import '../fake_auth.dart';
import '../test_helpers.dart';

Finder codeField() => find.descendant(of: find.byType(BfCodeInput), matching: find.byType(TextField));

Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

/// Verify is pushed on top of a home page, like after Sign up, so "go back to the first route" shows.
Future<void> openVerify(WidgetTester tester, FakeAuth auth) async {
  phoneSize(tester);
  await tester.pumpWidget(themed(Builder(
    builder: (context) => Scaffold(
      body: Center(
        child: TextButton(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => VerifyCodeScreen(email: 'moona@example.com', auth: auth))),
          child: const Text('home'),
        ),
      ),
    ),
  )));
  await tester.tap(find.text('home'));
  await settle(tester);
}

void main() {
  setUp(calmMotion);

  testWidgets('happy path: 6 digits submit by themselves and go back to the first route', (tester) async {
    final auth = FakeAuth();
    await openVerify(tester, auth);
    await tester.enterText(codeField(), '123456');
    await settle(tester);
    expect(auth.calls, ['verify:moona@example.com:123456']);
    expect(find.byType(VerifyCodeScreen), findsNothing);
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('a pasted " 123 456 " becomes 123456', (tester) async {
    final auth = FakeAuth();
    await openVerify(tester, auth);
    await tester.enterText(codeField(), ' 123 456 ');
    await settle(tester);
    expect(auth.calls, ['verify:moona@example.com:123456']);
  });

  testWidgets('5 digits do not submit; Confirm shows the error', (tester) async {
    final auth = FakeAuth();
    await openVerify(tester, auth);
    await tester.enterText(codeField(), '12345');
    await settle(tester);
    expect(auth.calls, isEmpty);
    await tester.tap(find.text('Confirm'));
    await settle(tester);
    expect(find.text('Enter the 6-digit code from your email.'), findsOneWidget);
  });

  testWidgets('an expired code shows the message and clears the boxes', (tester) async {
    final auth = FakeAuth()..wrongCode = true;
    await openVerify(tester, auth);
    await tester.enterText(codeField(), '000000');
    await settle(tester);
    expect(find.text(AuthMessages.badCode), findsOneWidget);
    expect(tester.widget<TextField>(codeField()).controller!.text, isEmpty);
    expect(find.byType(VerifyCodeScreen), findsOneWidget);
  });

  testWidgets('Resend code waits 60 s, then resends and waits again', (tester) async {
    final auth = FakeAuth();
    await openVerify(tester, auth);
    expect(find.text('Resend code in 0:60'), findsOneWidget);
    await tester.pump(const Duration(seconds: 30));
    expect(find.text('Resend code in 0:30'), findsOneWidget);
    expect(find.text('Resend code'), findsNothing);

    await tester.pump(const Duration(seconds: ResendCodeButton.waitSeconds - 30));
    await tester.pump();
    await tester.tap(find.text('Resend code'));
    await settle(tester);
    expect(auth.calls, ['resend:moona@example.com']);
    expect(find.textContaining('Resend code in 0:'), findsOneWidget);
  });

  testWidgets('the hidden input has no visible border in any state', (tester) async {
    await openVerify(tester, FakeAuth());
    final decoration = tester.widget<TextField>(codeField()).decoration!;
    expect(decoration.border, InputBorder.none);
    expect(decoration.enabledBorder, InputBorder.none);
    expect(decoration.focusedBorder, InputBorder.none);
    expect(decoration.errorBorder, InputBorder.none);
    expect(decoration.disabledBorder, InputBorder.none);
    expect(decoration.focusedErrorBorder, InputBorder.none);
    expect(decoration.filled, isFalse);
    expect(decoration.counterText, '');
  });

  testWidgets('entering digits highlights only the active box; the rest stay plain', (tester) async {
    await openVerify(tester, FakeAuth());
    await tester.enterText(codeField(), '12');
    await settle(tester);

    final boxes = tester
        .widgetList<AnimatedContainer>(
            find.descendant(of: find.byType(BfCodeInput), matching: find.byType(AnimatedContainer)))
        .toList();
    expect(boxes, hasLength(6));
    final widths = [for (final box in boxes) ((box.decoration as BoxDecoration).border as Border).top.width];
    // Box 3 (the next empty one) is the only one highlighted (2 px); the other five are 1 px.
    expect(widths.where((w) => w == 2), hasLength(1));
    expect(widths.where((w) => w == 1), hasLength(5));
  });

  testWidgets('pasting "123456" still fills all 6 boxes', (tester) async {
    final auth = FakeAuth()..delay = const Duration(milliseconds: 300);
    await openVerify(tester, auth);
    await tester.enterText(codeField(), '123456');
    await tester.pump();     // the boxes update at once, before auto-submit resolves

    final digits = tester
        .widgetList<Text>(find.descendant(of: find.byType(BfCodeInput), matching: find.byType(Text)))
        .map((t) => t.data)
        .join();
    expect(digits, '123456');

    await settle(tester);
    expect(auth.calls, ['verify:moona@example.com:123456']);
  });

  testWidgets('a second submit while verifying is ignored', (tester) async {
    final auth = FakeAuth()..delay = const Duration(milliseconds: 300);
    await openVerify(tester, auth);
    await tester.enterText(codeField(), '123456');
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Confirm'), findsNothing);                  // dots while verifying
    await tester.tap(find.byType(AuthPillButton), warnIfMissed: false);
    await tester.enterText(codeField(), '123456');               // a second paste
    await settle(tester);
    await settle(tester);
    expect(auth.calls, ['verify:moona@example.com:123456']);
  });
}
