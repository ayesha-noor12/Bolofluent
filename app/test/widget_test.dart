import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/api_client.dart';
import 'package:app/features/home/home_screen.dart';

void main() {
  testWidgets('Home screen shows the server status', (WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(
      home: HomeScreen(
        loadHealth: () async => {'status': 'ok', 'database': 'ok', 'languagetool': 'ok'},
      ),
    ));
    await tester.pump();   // let the fake answer arrive and the screen redraw

    expect(find.text('Bolo Fluent'), findsOneWidget);
    expect(find.text('Writing practice'), findsOneWidget);
    expect(find.textContaining('Server: ok'), findsOneWidget);
  });

  testWidgets('Home screen shows a friendly error when the server is down',
      (WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(
      home: HomeScreen(
        loadHealth: () async => throw ApiException('Cannot reach the server.'),
      ),
    ));
    await tester.pump();

    expect(find.text('Cannot reach the server.'), findsOneWidget);
  });
}