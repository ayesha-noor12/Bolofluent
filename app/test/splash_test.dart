import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/widgets/widgets.dart';
import 'package:app/features/onboarding/screens/splash_screen.dart';
import 'test_helpers.dart';

Finder logoImage(String path) =>
    find.byWidgetPredicate((w) => w is Image && w.image is AssetImage && (w.image as AssetImage).assetName == path);

/// Turns motion on (the mascot's own loops stay off) and records haptics.
List<String> motionOn(WidgetTester tester) {
  BfMotion.enabled = true;
  BfMascot.animate = false;
  final haptics = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method.startsWith('HapticFeedback')) haptics.add(call.method);
    return null;
  });
  addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
  return haptics;
}

void main() {
  setUp(calmMotion);      // no endless animations, no TTS in tests (UI_SPEC §10)

  testWidgets('no mascot, no tagline and no words: the only text is the name fallback', (tester) async {
    motionOn(tester);
    phoneSize(tester);
    await tester.pumpWidget(themed(const SplashScreen()));
    for (var ms = 0; ms <= 2800; ms += 200) {
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(BfImageMascot), findsNothing);
      expect(find.byType(BfMascot), findsNothing);
      final texts = tester.widgetList<Text>(find.byType(Text)).map((t) => t.data).toSet();
      expect(texts.difference({SplashScreen.name}), isEmpty, reason: 'at $ms ms: $texts');
    }
    for (final word in ['Speak English with confidence', 'Hello', 'Speak', 'Learn', 'Confident']) {
      expect(find.textContaining(word), findsNothing);
    }
  });

  testWidgets('shows logo_light.png as it is when it is bundled', (tester) async {
    BfAssets.debugKnown = {SplashScreen.lightLogo, 'assets/brand/logo.png'};
    phoneSize(tester);
    await tester.pumpWidget(themed(const SplashScreen()));
    await tester.pump(const Duration(seconds: 3));
    expect(SplashScreen.logo(), (path: SplashScreen.lightLogo, tint: false));
    expect(logoImage(SplashScreen.lightLogo), findsOneWidget);
    expect(find.ancestor(of: logoImage(SplashScreen.lightLogo), matching: find.byType(ColorFiltered)), findsNothing);
  });

  testWidgets('otherwise shows logo.png tinted white', (tester) async {
    BfAssets.debugKnown = {'assets/brand/logo.png'};
    phoneSize(tester);
    await tester.pumpWidget(themed(const SplashScreen()));
    await tester.pump(const Duration(seconds: 3));
    expect(logoImage('assets/brand/logo.png'), findsOneWidget);
    final tint = tester.widget<ColorFiltered>(
        find.ancestor(of: logoImage('assets/brand/logo.png'), matching: find.byType(ColorFiltered)));
    expect(tint.colorFilter, const ColorFilter.mode(Colors.white, BlendMode.srcIn));
  });

  testWidgets('with no logo file it shows "Bolo Fluent" in white', (tester) async {
    BfAssets.debugKnown = <String>{};
    phoneSize(tester);
    await tester.pumpWidget(themed(const SplashScreen()));
    await tester.pump(const Duration(seconds: 3));
    expect(SplashScreen.logo(), isNull);
    expect(find.byType(Image), findsNothing);
    final name = tester.widget<Text>(find.text(SplashScreen.name));
    expect(name.style?.color, Colors.white);
    expect(name.style?.fontWeight, FontWeight.w700);
  });

  testWidgets('with animations disabled the logo is there at once, over a still background', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final haptics = motionOn(tester);                     // only the phone setting turns motion off
    phoneSize(tester);
    var finished = false;
    await tester.pumpWidget(themed(SplashScreen(onFinished: () => finished = true)));
    await tester.pump();
    expect(find.text(SplashScreen.name), findsOneWidget);

    await tester.pump(SplashScreen.stillFade);
    await tester.pump();
    expect(finished, isTrue);
    expect(haptics, isEmpty);
    expect(tester.hasRunningAnimations, isFalse);         // static background, nothing loops
  });

  testWidgets('the logo appears at 1.8 s with one light haptic, and nothing before it', (tester) async {
    final haptics = motionOn(tester);
    phoneSize(tester);
    await tester.pumpWidget(themed(const SplashScreen()));
    await tester.pump();

    await tester.pump(const Duration(milliseconds: 1500));    // the icons are still morphing
    expect(find.text(SplashScreen.name), findsNothing);
    expect(haptics, isEmpty);

    await tester.pump(const Duration(milliseconds: 500));     // 2.0 s: the logo is coming in
    expect(find.text(SplashScreen.name), findsOneWidget);
    expect(haptics, hasLength(1));

    await tester.pump(const Duration(milliseconds: 800));     // 2.8 s: holding
    expect(haptics, hasLength(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('does not leave before the session check has finished', (tester) async {
    motionOn(tester);
    phoneSize(tester);
    final check = Completer<void>();
    var finished = false;
    await tester.pumpWidget(themed(SplashScreen(ready: check.future, onFinished: () => finished = true)));
    await tester.pump();

    await tester.pump(const Duration(seconds: 5));            // timeline long over, check still running
    expect(finished, isFalse);
    expect(find.text(SplashScreen.name), findsOneWidget);

    check.complete();                                         // the check completes late
    await tester.pump();
    expect(finished, isTrue);
    await tester.pump(SplashScreen.exitTime + const Duration(milliseconds: 20));   // the logo's exit
  });

  testWidgets('does not leave before the timeline has finished, even if the check is quick', (tester) async {
    motionOn(tester);
    phoneSize(tester);
    var finished = false;
    await tester.pumpWidget(themed(SplashScreen(ready: Future<void>.value(), onFinished: () => finished = true)));
    await tester.pump();

    await tester.pump(const Duration(milliseconds: 2400));
    expect(finished, isFalse);
    await tester.pump(const Duration(milliseconds: 300));     // 2.7 s: the timeline is done
    expect(finished, isTrue);
  });

  for (final screen in const [Size(320, 640), Size(430, 930)]) {
    testWidgets('the logo sits at the exact centre of a ${screen.width.toInt()}×${screen.height.toInt()} screen',
        (tester) async {
      motionOn(tester);
      phoneSize(tester, textScale: 1.3);
      tester.view.physicalSize = screen * 3;
      await tester.pumpWidget(themed(const SplashScreen()));
      for (var ms = 0; ms < 2800; ms += 200) {
        await tester.pump(const Duration(milliseconds: 200));
        expect(tester.takeException(), isNull, reason: 'at $ms ms');
      }
      final logo = tester.getRect(find.text(SplashScreen.name));
      expect(logo.center.dx, closeTo(screen.width / 2, 1));
      expect(logo.center.dy, closeTo(screen.height / 2, 1));
      expect(logo.width, lessThanOrEqualTo(screen.width * 0.6 * 1.03));
    });
  }
}
