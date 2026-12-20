import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/widgets/widgets.dart';
import 'package:app/features/auth/data/auth_service.dart';
import 'package:app/features/auth/screens/forgot_password_screen.dart';
import 'package:app/features/auth/screens/password_changed_screen.dart';
import 'package:app/features/auth/screens/reset_password_screen.dart';
import 'package:app/features/auth/widgets/auth_bear.dart';
import 'package:app/features/auth/widgets/auth_kit.dart';
import 'package:app/features/auth/widgets/resend_code_button.dart';

import '../fake_auth.dart';
import '../test_helpers.dart';

Finder field(String label) => find.descendant(
    of: find.byWidgetPredicate((w) => w is AuthPillField && w.label == label), matching: find.byType(TextField));
Finder codeField() => find.descendant(of: find.byType(BfCodeInput), matching: find.byType(TextField));

Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

Future<void> tapFinder(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await settle(tester);
}

Future<void> openReset(WidgetTester tester, FakeAuth auth) async {
  phoneSize(tester);
  await tester.pumpWidget(themed(ResetPasswordScreen(email: 'moona@example.com', auth: auth)));
  await settle(tester);
}

void main() {
  setUp(() {
    calmMotion();
    AuthBear.animate = false;
    BfAssets.debugKnown = AuthBear.pictures.toSet();
  });
  tearDown(() => AuthBear.animate = true);

  testWidgets('happy path: email → code → new password → Password updated', (tester) async {
    final auth = FakeAuth();
    phoneSize(tester);
    await tester.pumpWidget(themed(ForgotPasswordScreen(auth: auth)));
    await settle(tester);

    await tester.enterText(field('Email'), ' Moona@Example.com ');
    await tapFinder(tester, find.byType(AuthPillButton));
    await settle(tester);
    expect(auth.calls, ['sendReset:moona@example.com']);
    expect(find.byType(ResetPasswordScreen), findsOneWidget);

    await tester.enterText(codeField(), '123456');
    await tester.enterText(field('New password'), 'Fresh2026');
    await tester.enterText(field('Confirm new password'), 'Fresh2026');
    await settle(tester);
    expect(find.text('Medium'), findsOneWidget);                 // the strength bar
    await tapFinder(tester, find.byType(AuthPillButton));
    await settle(tester);

    expect(auth.calls, ['sendReset:moona@example.com', 'verifyReset:123456', 'updatePassword']);
    expect(find.byType(PasswordChangedScreen), findsOneWidget);
  });

  testWidgets('new password follows the same rules (not the email, confirm must match)', (tester) async {
    final auth = FakeAuth();
    await openReset(tester, auth);
    await tester.enterText(codeField(), '123456');
    await tester.enterText(field('New password'), 'moona');
    await tester.enterText(field('Confirm new password'), 'other');
    await tapFinder(tester, find.byType(AuthPillButton));
    expect(find.text('At least 8 characters.'), findsOneWidget);
    expect(find.text('Passwords do not match.'), findsOneWidget);
    expect(auth.calls, isEmpty);
  });

  testWidgets('an expired code shows the message, clears the boxes and keeps the password', (tester) async {
    final auth = FakeAuth()..wrongCode = true;
    await openReset(tester, auth);
    await tester.enterText(codeField(), '000000');
    await tester.enterText(field('New password'), 'Fresh2026');
    await tester.enterText(field('Confirm new password'), 'Fresh2026');
    await tapFinder(tester, find.byType(AuthPillButton));

    expect(find.text(AuthMessages.badCode), findsOneWidget);
    expect(auth.calls, ['verifyReset:000000']);                  // no updatePassword
    expect(tester.widget<TextField>(codeField()).controller!.text, isEmpty);
    expect(find.byType(PasswordChangedScreen), findsNothing);
  });

  testWidgets('Resend code waits 60 s, then sends a new code and waits again', (tester) async {
    final auth = FakeAuth();
    await openReset(tester, auth);
    expect(find.textContaining('Resend code in 0:'), findsOneWidget);
    expect(find.text('Resend code'), findsNothing);

    await tester.pump(const Duration(seconds: ResendCodeButton.waitSeconds));
    await tester.pump();
    await tapFinder(tester, find.text('Resend code'));
    expect(auth.calls, ['sendReset:moona@example.com']);
    expect(find.textContaining('Resend code in 0:'), findsOneWidget);
  });
}
