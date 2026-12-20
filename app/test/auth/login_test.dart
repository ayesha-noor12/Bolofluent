import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/widgets/widgets.dart';
import 'package:app/features/auth/data/auth_service.dart';
import 'package:app/features/auth/screens/login_screen.dart';
import 'package:app/features/auth/screens/verify_code_screen.dart';
import 'package:app/features/auth/widgets/auth_bear.dart';
import 'package:app/features/auth/widgets/auth_kit.dart';

import '../fake_auth.dart';
import '../test_helpers.dart';

Finder fieldBox(String label) => find.byWidgetPredicate((w) => w is AuthPillField && w.label == label);
Finder field(String label) => find.descendant(of: fieldBox(label), matching: find.byType(TextField));
Finder inputBox(String label) => find.descendant(of: fieldBox(label), matching: find.byType(AnimatedContainer)).first;
Finder loginButton() => find.byType(AuthPillButton);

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

Future<void> openLogin(WidgetTester tester, FakeAuth auth) async {
  phoneSize(tester);
  await tester.pumpWidget(themed(LoginScreen(auth: auth)));
  await settle(tester);
}

Future<void> fill(WidgetTester tester, {String email = 'moona@example.com', String password = 'Learn2026'}) async {
  await tester.enterText(field('Email'), email);
  await tester.enterText(field('Password'), password);
  await settle(tester);
}

void main() {
  setUp(() {
    calmMotion();
    AuthBear.animate = false;
    BfAssets.debugKnown = AuthBear.pictures.toSet();
  });
  tearDown(() => AuthBear.animate = true);

  testWidgets('signs in with the trimmed, lowercased email and the untouched password', (tester) async {
    final auth = FakeAuth();
    await openLogin(tester, auth);
    await fill(tester, email: ' Moona@Example.com ', password: ' Learn2026');
    await tapFinder(tester, loginButton());
    expect(auth.calls, ['signIn:moona@example.com']);
  });

  testWidgets('wrong email or password shows one generic message', (tester) async {
    final auth = FakeAuth()..signInError = FakeAuth.invalidCredentials;
    await openLogin(tester, auth);
    await fill(tester);
    await tapFinder(tester, loginButton());
    await settle(tester);
    expect(find.text(AuthMessages.invalidCredentials), findsOneWidget);
    expect(find.textContaining('Invalid login'), findsNothing);   // never the server text
  });

  testWidgets('an unconfirmed email sends a new code and opens Verify email', (tester) async {
    final auth = FakeAuth()..signInError = FakeAuth.notConfirmed;
    await openLogin(tester, auth);
    await fill(tester);
    await tapFinder(tester, loginButton());
    await settle(tester);
    expect(auth.calls, ['signIn:moona@example.com', 'resend:moona@example.com']);
    expect(find.byType(VerifyCodeScreen), findsOneWidget);
  });

  testWidgets('the Google bar is full width, 56 px, and calls signInWithGoogle', (tester) async {
    final auth = FakeAuth();
    await openLogin(tester, auth);
    final width = tester.getSize(inputBox('Email')).width;
    expect(tester.getSize(inputBox('Password')), Size(width, 56));
    expect(tester.getSize(loginButton()), Size(width, 56));
    expect(tester.getSize(find.byType(AuthGoogleButton)), Size(width, 56));
    expect(find.text(AuthGoogleButton.label), findsOneWidget);

    await tapFinder(tester, find.byType(AuthGoogleButton));
    expect(auth.calls, ['google']);
  });

  testWidgets('closing Google (no session) just stops the loader, with no error', (tester) async {
    final auth = FakeAuth()..delay = const Duration(milliseconds: 200);
    await openLogin(tester, auth);
    await tester.ensureVisible(find.byType(AuthGoogleButton));
    await tester.pump();
    await tester.tap(find.byType(AuthGoogleButton));
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.widget<AuthGoogleButton>(find.byType(AuthGoogleButton)).onPressed, isNull);   // busy
    await settle(tester);
    expect(tester.widget<AuthGoogleButton>(find.byType(AuthGoogleButton)).onPressed, isNotNull);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('a double tap on Log in calls signIn once', (tester) async {
    final auth = FakeAuth()..delay = const Duration(milliseconds: 300);
    await openLogin(tester, auth);
    await fill(tester);
    await tester.ensureVisible(loginButton());
    await tester.pump();
    await tester.tap(loginButton());
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(loginButton(), warnIfMissed: false);
    await settle(tester);
    await settle(tester);
    expect(auth.calls.where((c) => c.startsWith('signIn')), hasLength(1));
  });

  testWidgets('errors show first on submit, then update live', (tester) async {
    final auth = FakeAuth();
    await openLogin(tester, auth);
    await tester.enterText(field('Email'), 'moona');
    await settle(tester);
    expect(find.text('Enter a valid email.'), findsNothing);          // not before submit

    await tapFinder(tester, loginButton());
    expect(find.text('Enter a valid email.'), findsOneWidget);
    expect(find.text('Enter your password.'), findsOneWidget);

    await tester.enterText(field('Email'), 'moona@example.com');
    await settle(tester);
    expect(find.text('Enter a valid email.'), findsNothing);
    expect(auth.calls, isEmpty);
  });

  testWidgets('Next moves to Password, Done submits', (tester) async {
    final auth = FakeAuth();
    await openLogin(tester, auth);
    await tester.enterText(field('Email'), 'moona@example.com');
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pump();
    final passwordText = tester.widget<TextField>(field('Password'));
    expect(passwordText.focusNode!.hasFocus, isTrue);

    await tester.enterText(field('Password'), 'Learn2026');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settle(tester);
    expect(auth.calls, ['signIn:moona@example.com']);
  });

  testWidgets('fits a 320 × 640 phone without overflow', (tester) async {
    phoneSize(tester, textScale: 1.3);
    tester.view.physicalSize = const Size(960, 1920);
    await tester.pumpWidget(themed(LoginScreen(auth: FakeAuth())));
    await settle(tester);
    expect(tester.takeException(), isNull);
  });
}
