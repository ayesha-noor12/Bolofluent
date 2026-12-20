import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/widgets/widgets.dart';
import 'package:app/features/auth/screens/login_screen.dart';
import 'package:app/features/auth/screens/register_screen.dart';
import 'package:app/features/auth/screens/verify_code_screen.dart';
import 'package:app/features/auth/widgets/adult_confirm_row.dart' show TermsConfirmRow;
import 'package:app/features/auth/widgets/auth_bear.dart';
import 'package:app/features/auth/widgets/auth_kit.dart';

import '../fake_auth.dart';
import '../test_helpers.dart';

Finder fieldBox(String label) => find.byWidgetPredicate((w) => w is AuthPillField && w.label == label);
Finder field(String label) => find.descendant(of: fieldBox(label), matching: find.byType(TextField));

/// The 56 px input box of a field (below its label).
Finder inputBox(String label) => find.descendant(of: fieldBox(label), matching: find.byType(AnimatedContainer)).first;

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

Future<void> tapText(WidgetTester tester, String text) => tapFinder(tester, find.text(text).last);

Future<void> openSignUp(WidgetTester tester, FakeAuth auth) async {
  phoneSize(tester);
  await tester.pumpWidget(themed(RegisterScreen(auth: auth)));
  await settle(tester);
}

Future<void> fillValid(WidgetTester tester, {String name = 'Moona Q', String email = 'moona@example.com'}) async {
  await tester.enterText(field('Full name'), name);
  await tester.enterText(field('Email'), email);
  await tester.enterText(field('Password'), 'Learn2026');
  await tester.enterText(field('Confirm password'), 'Learn2026');
  await settle(tester);
  await tapText(tester, TermsConfirmRow.label);
}

Finder submit() => find.byType(AuthPillButton);

void main() {
  setUp(() {
    calmMotion();
    AuthBear.animate = false;
    BfAssets.debugKnown = AuthBear.pictures.toSet();
  });
  tearDown(() => AuthBear.animate = true);

  testWidgets('fields come in order, with a Confirm password field', (tester) async {
    await openSignUp(tester, FakeAuth());
    final order = ['Full name', 'Email', 'Password', 'Confirm password'];
    final tops = [for (final label in order) tester.getTopLeft(fieldBox(label)).dy];
    expect(tops, orderedEquals([...tops]..sort()));
    // Terms comes after the fields, then Create account.
    expect(tester.getTopLeft(find.text(TermsConfirmRow.label)).dy, greaterThan(tops.last));
    expect(tester.getTopLeft(submit()).dy, greaterThan(tester.getTopLeft(find.text(TermsConfirmRow.label)).dy));
    expect(find.text(RegisterScreen.submitLabel), findsWidgets);
    expect(find.text('Sign up'), findsNothing);
  });

  testWidgets('there is no age checkbox anywhere on Sign up', (tester) async {
    await openSignUp(tester, FakeAuth());
    expect(find.textContaining('18'), findsNothing);
  });

  testWidgets('a confirm mismatch shows the error, and it clears live when the password changes', (tester) async {
    final auth = FakeAuth();
    await openSignUp(tester, auth);
    await tester.enterText(field('Full name'), 'Moona Q');
    await tester.enterText(field('Email'), 'moona@example.com');
    await tester.enterText(field('Password'), 'Learn2026');
    await tester.enterText(field('Confirm password'), 'Learn2027');
    await tapText(tester, TermsConfirmRow.label);
    await tapFinder(tester, submit());

    expect(find.text('Passwords do not match.'), findsOneWidget);
    expect(auth.calls, isEmpty);

    await tester.enterText(field('Password'), 'Learn2027');   // now they match
    await settle(tester);
    expect(find.text('Passwords do not match.'), findsNothing);
  });

  testWidgets('the bear covers its eyes on Confirm password too', (tester) async {
    await openSignUp(tester, FakeAuth());
    await tapFinder(tester, field('Confirm password'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byWidgetPredicate((w) => w is Image && w.image is AssetImage &&
        (w.image as AssetImage).assetName == AuthBear.cover), findsOneWidget);
  });

  testWidgets('every field is 52 px high; the button and the Google bar share the same width', (tester) async {
    await openSignUp(tester, FakeAuth());
    final width = tester.getSize(inputBox('Full name')).width;
    for (final label in ['Full name', 'Email', 'Password', 'Confirm password']) {
      expect(tester.getSize(inputBox(label)), Size(width, 52), reason: label);
    }
    expect(tester.getSize(submit()), Size(width, 56));
    expect(tester.getSize(find.byType(AuthGoogleButton)), Size(width, 56));
    expect(find.text(AuthGoogleButton.label), findsOneWidget);
    // 12 px between fields.
    final gap = tester.getTopLeft(fieldBox('Email')).dy - tester.getBottomLeft(fieldBox('Full name')).dy;
    expect(gap, 12);
  });

  testWidgets('on a 412×915 phone, Create account is visible without scrolling', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(themed(RegisterScreen(auth: FakeAuth())));
    await settle(tester);

    final buttonRect = tester.getRect(submit());
    expect(buttonRect.bottom, lessThanOrEqualTo(915));
    expect(buttonRect.top, greaterThanOrEqualTo(0));
  });

  testWidgets('Create account is disabled until the Terms are ticked', (tester) async {
    final auth = FakeAuth();
    await openSignUp(tester, auth);
    expect(tester.widget<AuthPillButton>(submit()).onPressed, isNull);
    await tapFinder(tester, submit());
    expect(find.text('Enter your name.'), findsNothing);
    expect(auth.calls, isEmpty);

    await tapText(tester, TermsConfirmRow.label);
    expect(tester.widget<AuthPillButton>(submit()).onPressed, isNotNull);
  });

  testWidgets('a valid submit sends the trimmed, lowercased email and opens Verify', (tester) async {
    final auth = FakeAuth();
    await openSignUp(tester, auth);
    await fillValid(tester, name: '  Moona   Q ', email: '  Moona@Example.COM ');
    await tapFinder(tester, submit());
    await settle(tester);

    expect(auth.calls, ['signUp:moona@example.com']);
    expect(auth.lastSignUp!.fullName, 'Moona Q');
    expect(auth.lastSignUp!.password, 'Learn2026');
    expect(find.byType(VerifyCodeScreen), findsOneWidget);
  });

  testWidgets('"already exists" shows the message and "Log in instead"', (tester) async {
    final auth = FakeAuth()..signUpError = FakeAuth.alreadyExists;
    await openSignUp(tester, auth);
    await fillValid(tester);
    await tapFinder(tester, submit());

    expect(find.textContaining('An account with this email already exists'), findsOneWidget);
    expect(find.text(RegisterScreen.loginInstead), findsOneWidget);
    expect(find.byType(VerifyCodeScreen), findsNothing);

    await tapText(tester, RegisterScreen.loginInstead);
    await settle(tester);
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('a double tap on Create account signs up once', (tester) async {
    final auth = FakeAuth()..delay = const Duration(milliseconds: 300);
    await openSignUp(tester, auth);
    await fillValid(tester);
    await tester.ensureVisible(submit());
    await tester.pump();
    await tester.tap(submit());
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(submit(), warnIfMissed: false);
    await settle(tester);
    await settle(tester);
    await settle(tester);
    expect(auth.calls.where((c) => c.startsWith('signUp')), hasLength(1));
    expect(find.byType(VerifyCodeScreen), findsOneWidget);
  });

  testWidgets('Continue with Google calls signInWithGoogle', (tester) async {
    final auth = FakeAuth();
    await openSignUp(tester, auth);
    await tapText(tester, AuthGoogleButton.label);
    expect(auth.calls, ['google']);
  });
}
