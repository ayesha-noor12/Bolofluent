import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/repositories.dart';
import 'package:app/core/widgets/widgets.dart';
import 'package:app/features/auth/screens/forgot_password_screen.dart';
import 'package:app/features/auth/screens/login_screen.dart';
import 'package:app/features/auth/screens/register_screen.dart';
import 'package:app/features/auth/screens/reset_password_screen.dart';
import 'package:app/features/auth/screens/verify_code_screen.dart';
import 'package:app/features/home/home_screen.dart';
import 'package:app/features/learning/screens/lesson_player_screen.dart';
import 'package:app/features/profile/screens/profile_screen.dart';
import 'package:app/features/progress/screens/progress_screen.dart';
import 'package:app/features/quiz/quiz_models.dart';
import 'package:app/features/quiz/quiz_result_screen.dart';
import 'package:app/features/quiz/quiz_screen.dart';
import 'package:app/features/writing/writing_editor_screen.dart';

import '../fake_auth.dart';
import '../test_helpers.dart';

/// Every screen must sit on the ONE shared gradient (`BfBackground`), painted once by the page
/// route, and must not paint any flat colour, pattern or gradient of its own behind the content.
void expectOnlySharedBackground(WidgetTester tester, String screenName) {
  // (a) the shared gradient is present.
  expect(find.byType(BfBackground), findsWidgets, reason: '$screenName: no BfBackground in the tree');

  // (b) no Scaffold paints its own opaque background (every Scaffold must stay see-through).
  for (final scaffold in tester.widgetList<Scaffold>(find.byType(Scaffold))) {
    final color = scaffold.backgroundColor;
    expect(color == null || color == Colors.transparent, isTrue,
        reason: '$screenName: a Scaffold has backgroundColor $color');
  }

  // (c) no other full-screen layer (a Positioned.fill straight onto a DecoratedBox, ColoredBox
  // or Container) paints a colour, pattern or gradient of its own, outside the shared BfBackground.
  for (final element in find.byType(Positioned).evaluate()) {
    final positioned = element.widget as Positioned;
    final fills = positioned.left == 0 && positioned.top == 0 && positioned.right == 0 && positioned.bottom == 0;
    if (!fills) continue;
    if (element.findAncestorWidgetOfExactType<BfBackground>() != null) continue;    // the shared one itself

    Widget? child = positioned.child;
    while (true) {
      final current = child;
      if (current is IgnorePointer) {
        child = current.child;
      } else if (current is ExcludeSemantics) {
        child = current.child;
      } else if (current is RepaintBoundary) {
        child = current.child;
      } else {
        break;
      }
    }
    expect(child, isNot(isA<DecoratedBox>()),
        reason: '$screenName: a Positioned.fill paints its own DecoratedBox background');
    expect(child, isNot(isA<ColoredBox>()),
        reason: '$screenName: a Positioned.fill paints its own ColoredBox background');
    expect(child, isNot(isA<Container>()),
        reason: '$screenName: a Positioned.fill paints its own Container background');
  }
}

QuizResult _fakeQuizResult() => QuizResult(
      attemptId: 1,
      status: 'passed',
      score: 90,
      passMark: 70,
      correctCount: 9,
      total: 10,
      weakTopics: const [],
      promoted: false,
      checkpointUnlocked: false,
      courseCompleted: false,
    );

void main() {
  setUp(calmMotion);

  final screens = <String, WidgetBuilder>{
    'Login': (_) => LoginScreen(auth: FakeAuth()),
    'Sign up': (_) => RegisterScreen(auth: FakeAuth()),
    'Verify email': (_) => VerifyCodeScreen(email: 'moona@example.com', auth: FakeAuth()),
    'Forgot password': (_) => ForgotPasswordScreen(auth: FakeAuth()),
    'Reset password': (_) => ResetPasswordScreen(email: 'moona@example.com', auth: FakeAuth()),
    'Home': (_) => HomeScreen(auth: FakeAuth(), onOpenLearn: () {}, onOpenPractice: () {}),
    'Lesson': (_) => LessonPlayerScreen(lessonId: 101, repository: Repositories.learning()),
    'Quiz': (_) => const QuizScreen(),
    'Quiz result': (_) => QuizResultScreen(result: _fakeQuizResult()),
    'Writing': (_) => const WritingEditorScreen(topic: 'My weekend'),
    'Progress': (_) => const ProgressScreen(),
    'Profile': (_) => ProfileScreen(auth: FakeAuth(), healthCheck: () async => {'status': 'ok'}),
  };

  for (final entry in screens.entries) {
    testWidgets('${entry.key} sits on the shared gradient only', (tester) async {
      phoneSize(tester);
      await tester.pumpWidget(themed(Builder(builder: entry.value)));
      await pumpABit(tester);
      expectOnlySharedBackground(tester, entry.key);
    });
  }
}
