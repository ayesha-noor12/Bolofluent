import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/widgets/widgets.dart';
import 'test_helpers.dart';

void main() {
  setUp(calmMotion);      // no endless animations, no TTS in tests (UI_SPEC §10)

  testWidgets('The mascot can draw every mood', (tester) async {
    for (final mood in MascotMood.values) {
      await tester.pumpWidget(MaterialApp(home: Center(child: BfMascot(mood: mood))));
      await tester.pump();
    }
    expect(find.byType(BfMascot), findsOneWidget);
  });

  test('The moods map to the eight mascot PNG names (sleep reuses idle)', () {
    final paths = {for (final mood in MascotMood.values) BfImageMascot.assetFor(mood)};
    expect(paths, hasLength(8));
    expect(BfImageMascot.assetFor(MascotMood.sleep), BfImageMascot.assetFor(MascotMood.idle));
    for (final path in paths) {
      expect(path, startsWith('assets/mascot/mascot_'));
      expect(path, endsWith('.png'));
    }
  });

  testWidgets('With no PNG in the app, the image mascot falls back to the painted one', (tester) async {
    BfAssets.debugKnown = <String>{};                       // the asset manifest lists no mascot
    for (final mood in MascotMood.values) {
      await tester.pumpWidget(MaterialApp(home: Center(child: BfImageMascot(mood: mood, size: 160))));
      await tester.pump();
      expect(find.byType(BfMascot), findsOneWidget);
      expect(find.byType(Image), findsNothing);
      expect(tester.widget<BfMascot>(find.byType(BfMascot)).mood, mood);
    }
  });

  testWidgets('A mood switch keeps showing a mascot, and drop-in does not break the fallback', (tester) async {
    BfAssets.debugKnown = <String>{};
    await tester.pumpWidget(const MaterialApp(home: Center(child: BfImageMascot(mood: MascotMood.idle, dropIn: true))));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpWidget(const MaterialApp(home: Center(child: BfImageMascot(mood: MascotMood.celebrate))));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(BfMascot), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
