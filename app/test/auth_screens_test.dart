import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/theme/app_theme.dart';
import 'package:app/core/widgets/widgets.dart';
import 'package:app/features/auth/screens/forgot_password_screen.dart';
import 'package:app/features/auth/screens/login_screen.dart';
import 'package:app/features/auth/screens/password_changed_screen.dart';
import 'package:app/features/auth/screens/register_screen.dart';
import 'package:app/features/auth/screens/reset_password_screen.dart';
import 'package:app/features/auth/screens/verify_code_screen.dart';
import 'package:app/features/auth/widgets/adult_confirm_row.dart' show TermsConfirmRow;
import 'package:app/features/auth/widgets/auth_kit.dart';

import 'fake_auth.dart';
import 'test_helpers.dart';

/// A 360 × 800 dp phone (UI_SPEC §1: every screen must work at 360 dp).
void usePhoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

Widget app(Widget home) => MaterialApp(theme: AppTheme.light(), home: home);

/// Fixed time instead of pumpAndSettle (the mascot and dots may loop).
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

/// The text box inside the pill field named [label].
Finder field(String label) => find.descendant(
    of: find.byWidgetPredicate((w) => w is AuthPillField && w.label == label), matching: find.byType(TextField));

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.pump();
  await tester.tap(find.text(text).last);
  await settle(tester);
}

/// Sign up: the title and the submit button share the same text ("Create account"), and the
/// title now sits in the overlay above the bear, so `tapText` can't tell them apart. Tap the
/// button itself instead.
Future<void> tapSignUpSubmit(WidgetTester tester) async {
  final finder = find.byType(AuthPillButton);
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await settle(tester);
}

Future<void> tapTooltip(WidgetTester tester, String tooltip) async {
  await tester.ensureVisible(find.byTooltip(tooltip));
  await tester.pump();
  await tester.tap(find.byTooltip(tooltip));
  await settle(tester);
}

void main() {
  setUp(calmMotion);      // BfMascot.animate = false, no loops, no TTS (UI_SPEC §10)

  group('Log in', () {
    testWidgets('shows its title, background, mascot and Google, and no Facebook', (tester) async {
      usePhoneSize(tester);
      await tester.pumpWidget(app(LoginScreen(auth: FakeAuth())));
      await settle(tester);

      expect(find.text(LoginScreen.title), findsOneWidget);
      expect(find.byType(BfBackground), findsOneWidget);
      expect(find.byType(BfImageMascot), findsOneWidget);
      expect(find.text(AuthGoogleButton.label), findsOneWidget);
      expect(find.textContaining('Facebook'), findsNothing);
      expect(find.byTooltip('Continue with Facebook'), findsNothing);
    });

    testWidgets('shows field errors when empty, then signs in with the typed email', (tester) async {
      usePhoneSize(tester);
      final auth = FakeAuth();
      await tester.pumpWidget(app(LoginScreen(auth: auth)));
      await settle(tester);

      await tapText(tester, 'Log in');
      expect(find.text('Enter your email.'), findsOneWidget);
      expect(find.text('Enter your password.'), findsOneWidget);
      expect(auth.calls, isEmpty);

      await tester.enterText(field('Email'), 'moona@example.com');
      await tester.enterText(field('Password'), 'Learn2026');
      await settle(tester);
      expect(find.text('Enter your email.'), findsNothing);   // fixed fields clear their message
      await tapText(tester, 'Log in');
      expect(auth.calls, ['signIn:moona@example.com']);
    });

    testWidgets('"Forgot password?" opens the Forgot screen', (tester) async {
      usePhoneSize(tester);
      await tester.pumpWidget(app(LoginScreen(auth: FakeAuth())));
      await settle(tester);
      await tapText(tester, 'Forgot password?');
      expect(find.byType(ForgotPasswordScreen), findsOneWidget);
      expect(find.text(ForgotPasswordScreen.title), findsOneWidget);
    });

    testWidgets('"Continue with Google" starts Google sign-in', (tester) async {
      usePhoneSize(tester);
      final auth = FakeAuth();
      await tester.pumpWidget(app(LoginScreen(auth: auth)));
      await settle(tester);
      await tapText(tester, AuthGoogleButton.label);
      expect(auth.calls, ['google']);
    });

    testWidgets('"Sign up" opens Sign up on top; its "Log in" goes back to the same Log in', (tester) async {
      usePhoneSize(tester);
      await tester.pumpWidget(app(LoginScreen(auth: FakeAuth())));
      await settle(tester);
      await tapText(tester, 'Sign up');
      await settle(tester);
      expect(find.byType(RegisterScreen), findsOneWidget);
      expect(find.byType(LoginScreen), findsNothing);

      await tapText(tester, 'Log in');
      await settle(tester);
      expect(find.byType(RegisterScreen), findsNothing);
      expect(find.byType(LoginScreen), findsOneWidget);
      // Log in is the first route again: no back button on it.
      expect(find.byTooltip('Back'), findsNothing);
    });
  });

  group('Sign up', () {
    testWidgets('shows its title and the password strength bar', (tester) async {
      usePhoneSize(tester);
      await tester.pumpWidget(app(RegisterScreen(auth: FakeAuth())));
      await settle(tester);

      expect(find.text(RegisterScreen.title), findsWidgets);
      expect(find.text('Already have an account? '), findsOneWidget);
      expect(find.text('Weak'), findsNothing);                           // hidden while empty
      await tester.enterText(field('Password'), 'abc');
      await settle(tester);
      expect(find.text('Weak'), findsOneWidget);
      await tester.enterText(field('Password'), 'Learn2026');
      await settle(tester);
      expect(find.text('Medium'), findsOneWidget);
      await tester.enterText(field('Password'), 'Learn-2026-Now');
      await settle(tester);
      expect(find.text('Strong'), findsOneWidget);
    });

    testWidgets('empty fields show errors; nothing is sent', (tester) async {
      usePhoneSize(tester);
      final auth = FakeAuth();
      await tester.pumpWidget(app(RegisterScreen(auth: auth)));
      await settle(tester);

      await tapText(tester, TermsConfirmRow.label);
      await tapSignUpSubmit(tester);
      expect(find.text('Enter your name.'), findsOneWidget);
      expect(find.text('Enter your email.'), findsOneWidget);
      expect(find.text('Enter a password.'), findsOneWidget);
      expect(find.text('Confirm your password.'), findsOneWidget);
      expect(auth.calls, isEmpty);
    });

    testWidgets('signs up with the typed values and opens Verify code', (tester) async {
      usePhoneSize(tester);
      final auth = FakeAuth();
      await tester.pumpWidget(app(RegisterScreen(auth: auth)));
      await settle(tester);

      await tester.enterText(field('Full name'), 'Moona Q');
      await tester.enterText(field('Email'), 'moona@example.com');
      await tester.enterText(field('Password'), 'Learn2026');
      await tester.enterText(field('Confirm password'), 'Learn2026');
      await settle(tester);
      await tapText(tester, TermsConfirmRow.label);
      await tapSignUpSubmit(tester);
      await settle(tester);

      expect(auth.calls, ['signUp:moona@example.com']);
      expect(find.byType(VerifyCodeScreen), findsOneWidget);
    });

    testWidgets('"Log in" in the footer cross-fades to Log in', (tester) async {
      usePhoneSize(tester);
      await tester.pumpWidget(app(RegisterScreen(auth: FakeAuth())));
      await settle(tester);
      await tapText(tester, 'Log in');
      await settle(tester);
      expect(find.byType(LoginScreen), findsOneWidget);
    });
  });

  testWidgets('Verify code submits by itself after 6 digits', (tester) async {
    usePhoneSize(tester);
    final auth = FakeAuth();
    await tester.pumpWidget(app(VerifyCodeScreen(email: 'moona@example.com', auth: auth)));
    await settle(tester);

    expect(find.textContaining('moona@example.com', findRichText: true), findsOneWidget);
    await tester.enterText(find.byType(TextField), '123456');
    await settle(tester);
    expect(auth.calls, ['verify:moona@example.com:123456']);
  });

  testWidgets('Verify code shows the error for a wrong code', (tester) async {
    usePhoneSize(tester);
    final auth = FakeAuth()..wrongCode = true;
    await tester.pumpWidget(app(VerifyCodeScreen(email: 'moona@example.com', auth: auth)));
    await settle(tester);

    await tester.enterText(find.byType(TextField), '000000');
    await settle(tester);
    expect(find.text('This code is wrong or has expired.'), findsOneWidget);
  });

  testWidgets('Every auth screen fits a 320 px phone with text scale 1.3', (tester) async {
    phoneSize(tester, textScale: 1.3);
    tester.view.physicalSize = const Size(960, 1920);       // 320 × 640 dp
    final screens = <Widget>[
      LoginScreen(auth: FakeAuth()),
      RegisterScreen(auth: FakeAuth()),
      VerifyCodeScreen(email: 'a.very.long.address@example.com', auth: FakeAuth()),
      ForgotPasswordScreen(auth: FakeAuth()),
      ResetPasswordScreen(email: 'a.very.long.address@example.com', auth: FakeAuth()),
      const PasswordChangedScreen(),
    ];
    for (final screen in screens) {
      await tester.pumpWidget(app(screen));
      await settle(tester);
      expect(tester.takeException(), isNull, reason: '${screen.runtimeType} overflowed');
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -2000));
      await settle(tester);
      expect(tester.takeException(), isNull, reason: '${screen.runtimeType} overflowed when scrolled');
    }
  });

  testWidgets('Errors on a small phone with large text still fit', (tester) async {
    phoneSize(tester, textScale: 1.3);
    tester.view.physicalSize = const Size(960, 1920);
    await tester.pumpWidget(app(RegisterScreen(auth: FakeAuth())));
    await settle(tester);
    await tapText(tester, TermsConfirmRow.label);
    await tapSignUpSubmit(tester);
    await settle(tester);
    expect(find.text('Enter your name.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
