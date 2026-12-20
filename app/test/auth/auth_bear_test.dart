import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/widgets/widgets.dart';
import 'package:app/features/auth/screens/forgot_password_screen.dart';
import 'package:app/features/auth/screens/login_screen.dart';
import 'package:app/features/auth/screens/register_screen.dart';
import 'package:app/features/auth/widgets/auth_bear.dart';
import 'package:app/features/auth/widgets/auth_kit.dart';

import '../fake_auth.dart';
import '../test_helpers.dart';

Finder bearPicture(String path) =>
    find.byWidgetPredicate((w) => w is Image && w.image is AssetImage && (w.image as AssetImage).assetName == path);

Finder field(String label) => find.descendant(
    of: find.byWidgetPredicate((w) => w is AuthPillField && w.label == label), matching: find.byType(TextField));

/// Lets the 180 ms picture cross-fade (and a dip) finish; no looping animation is waited for.
Future<void> settleSwap(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

/// Only [path] is on screen (the old picture has faded out).
void expectPicture(String path) {
  for (final other in AuthBear.pictures) {
    expect(bearPicture(other), other == path ? findsOneWidget : findsNothing, reason: other);
  }
}

void main() {
  setUp(() {
    calmMotion();
    AuthBear.animate = false;                   // no blink timer, no breathing in tests
    BfAssets.debugKnown = AuthBear.pictures.toSet();
  });
  tearDown(() => AuthBear.animate = true);

  Future<void> openLogin(WidgetTester tester) async {
    phoneSize(tester);
    await tester.pumpWidget(themed(LoginScreen(auth: FakeAuth())));
    await settleSwap(tester);
  }

  testWidgets('shows bear_look by default', (tester) async {
    await openLogin(tester);
    expectPicture(AuthBear.look);
    expect(find.byType(BfImageMascot), findsNothing);
  });

  testWidgets('focusing the password covers the eyes; the eye toggle peeks; unfocus watches again',
      (tester) async {
    await openLogin(tester);

    await tester.tap(field('Email'));
    await settleSwap(tester);
    expectPicture(AuthBear.look);                       // other fields: watching

    await tester.tap(field('Password'));
    await settleSwap(tester);
    expectPicture(AuthBear.cover);

    await tester.tap(find.byTooltip('Show password'));  // the bear peeks
    await settleSwap(tester);
    expectPicture(AuthBear.look);

    await tester.tap(find.byTooltip('Hide password'));  // and covers again
    await settleSwap(tester);
    expectPicture(AuthBear.cover);

    FocusManager.instance.primaryFocus?.unfocus();
    await settleSwap(tester);
    expectPicture(AuthBear.look);
  });

  testWidgets('the controller follows focus and the reveal eye', (tester) async {
    final password = FocusNode();
    final other = FocusNode();
    final bear = AuthBearController(passwordFields: [password]);
    addTearDown(() {
      bear.dispose();
      password.dispose();
      other.dispose();
    });
    await tester.pumpWidget(themed(Scaffold(
      body: Column(children: [
        TextField(focusNode: other),
        TextField(focusNode: password),
      ]),
    )));

    expect(bear.pose, BearPose.watching);
    password.requestFocus();
    await tester.pump();
    expect(bear.pose, BearPose.covering);
    bear.setRevealed(password, true);
    expect(bear.pose, BearPose.watching);
    bear.setRevealed(password, false);
    expect(bear.pose, BearPose.covering);
    other.requestFocus();
    await tester.pump();
    expect(bear.pose, BearPose.watching);
  });

  testWidgets('a missing picture falls back to the app mascot', (tester) async {
    BfAssets.debugKnown = <String>{};
    await openLogin(tester);
    expect(find.byType(BfImageMascot), findsOneWidget);
    await tester.tap(field('Password'));
    await settleSwap(tester);
    expect(tester.widget<BfImageMascot>(find.byType(BfImageMascot)).mood, MascotMood.coverEyes);
  });

  testWidgets('with motion on, blinks, bounces and shakes run without errors', (tester) async {
    AuthBear.animate = true;
    BfMotion.enabled = true;
    await openLogin(tester);
    // A blink comes within 2.5–5 s and lasts 140 ms.
    var blinked = false;
    for (var i = 0; i < 60 && !blinked; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      blinked = bearPicture(AuthBear.blink).evaluate().isNotEmpty;
    }
    expect(blinked, isTrue);

    await tester.tap(find.text('Log in').last);         // empty form → the bear shakes
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);

    // Unmount while the loops run: everything is disposed.
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
  });

  for (final screen in const [Size(320, 640), Size(430, 930)]) {
    testWidgets('the bear sits top-centre with its chest behind the card on '
        '${screen.width.toInt()}×${screen.height.toInt()}', (tester) async {
      phoneSize(tester, textScale: 1.3);
      tester.view.physicalSize = screen * 3;
      for (final (page, scale) in <(Widget, double)>[
        (LoginScreen(auth: FakeAuth()), 1.0),
        (RegisterScreen(auth: FakeAuth()), RegisterScreen.bearScale),    // smaller: the card starts higher
        (ForgotPasswordScreen(auth: FakeAuth()), 1.0),
      ]) {
        await tester.pumpWidget(themed(page));
        await settleSwap(tester);
        expect(tester.takeException(), isNull, reason: '${page.runtimeType}');
        final bear = tester.getRect(find.byType(AuthBear));
        expect(bear.center.dx, closeTo(screen.width / 2, 1));
        expect(bear.width, closeTo(screen.width * AuthBearScaffold.bearShare * scale, 1));
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -2000));
        await settleSwap(tester);
        expect(tester.takeException(), isNull, reason: '${page.runtimeType} scrolled');
      }
    });
  }
}
