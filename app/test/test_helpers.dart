import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/repositories.dart';
import 'package:app/core/theme/app_theme.dart';
import 'package:app/core/widgets/widgets.dart';

/// No endless or delayed animations in tests (UI_SPEC §10), and no text-to-speech calls.
void calmMotion() {
  BfMascot.animate = false;
  BfMotion.enabled = false;
  BfAudioButton.speak = (_) async {};
  BfAssets.debugKnown = <String>{};   // no PNGs in tests → painted mascot and drawn fallbacks
  Repositories.resetDemo();           // a fresh demo learner: no state leaks between tests
}

/// A 360 × 800 dp phone.
void phoneSize(WidgetTester tester, {double textScale = 1}) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

Widget themed(Widget home) => MaterialApp(theme: AppTheme.light(), home: home);

/// pump twice: build, then let short (non-looping) animations and zero-delay futures finish.
Future<void> pumpABit(WidgetTester tester, [Duration time = const Duration(milliseconds: 600)]) async {
  await tester.pump();
  await tester.pump(time);
}

/// Scrolls the first scrollable until [text] is built and visible, then taps it.
Future<void> tapOn(WidgetTester tester, String text) async {
  final target = find.text(text);
  if (target.evaluate().isEmpty) {
    await tester.scrollUntilVisible(target, 120, scrollable: find.byType(Scrollable).first);
  }
  await tester.ensureVisible(target.first);
  await tester.pump();
  await tester.tap(target.first);
  await pumpABit(tester);
}
