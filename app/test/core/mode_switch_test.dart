import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/api_client.dart';
import 'package:app/core/config.dart';
import 'package:app/core/repositories.dart';
import 'package:app/features/auth/data/auth_actions.dart';
import 'package:app/features/auth/data/auth_service.dart';
import 'package:app/features/home/home_screen.dart';
import 'package:app/features/learning/data/word_bank.dart';
import 'package:app/features/learning/demo_learning_repository.dart';
import 'package:app/features/learning/screens/lesson_player_screen.dart';
import 'package:app/features/peers/data/peer_repository.dart';
import 'package:app/features/placement/data/demo_placement_repository.dart';
import 'package:app/features/profile/data/settings_repository.dart';
import 'package:app/features/progress/data/demo_progress_repository.dart';
import 'package:app/features/progress/screens/progress_screen.dart';
import 'package:app/features/pronunciation/data/pronunciation_repository.dart';
import 'package:app/features/quiz/demo_quiz_repository.dart';
import 'package:app/features/quiz/quiz_screen.dart';
import 'package:app/features/speaking/data/speaking_repository.dart';
import 'package:app/features/writing/demo_writing_repository.dart';
import 'package:app/features/writing/writing_editor_screen.dart';
import 'package:app/features/writing/writing_result_screen.dart';

import '../fake_auth.dart';
import '../test_helpers.dart';

/// Counts every backend call. Demo mode must leave it at zero.
class SpyApiClient extends ApiClient {
  SpyApiClient() : super.forTesting();

  final List<String> calls = [];

  @override
  Future<Map<String, dynamic>> get(String path) async {
    calls.add('GET $path');
    throw ApiException('The backend must not be called in demo mode.');
  }

  @override
  Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body) async {
    calls.add('POST $path');
    throw ApiException('The backend must not be called in demo mode.');
  }
}

void main() {
  late SpyApiClient spy;

  setUp(() {
    calmMotion();
    spy = SpyApiClient();
    ApiClient.debugInstance = spy;
  });
  tearDown(() => ApiClient.debugInstance = null);

  test('the default build uses demo data (USE_BACKEND is false)', () {
    expect(useBackend, isFalse);
  });

  test('every module repository is the demo one; auth is the real Supabase AuthService', () {
    expect(Repositories.learning(), isA<DemoLearningRepository>());
    expect(Repositories.quiz(), isA<DemoQuizRepository>());
    expect(Repositories.writing(), isA<DemoWritingRepository>());
    expect(Repositories.placement(), isA<DemoPlacementRepository>());
    expect(Repositories.progress(), isA<DemoProgressRepository>());
    expect(Repositories.settings(), isA<DemoSettingsRepository>());
    expect(Repositories.peers(), isA<DemoPeerRepository>());
    expect(Repositories.pronunciation(), isA<DemoPronunciationRepository>());
    expect(Repositories.speaking(), isA<DemoSpeakingRepository>());
    expect(Repositories.wordBank(), isA<DemoWordBankRepository>());

    final auth = Repositories.auth();
    expect(auth, isA<AuthActions>());
    expect(auth, same(AuthService.instance));
  });

  test('demo modules share one learner: a lesson, quiz and writing check add XP everywhere', () async {
    final progress = Repositories.progress();
    final xpBefore = (await progress.overview()).xp;

    final learning = Repositories.learning();
    for (final lesson in (await learning.currentLevel()).lessons) {
      await learning.completeLesson(lesson.lessonId);
    }
    final quiz = Repositories.quiz() as DemoQuizRepository;
    final started = await quiz.start('level_end');
    final result = await quiz.submit(started.attemptId, quiz.answerKey());
    expect(result.promoted, isTrue);
    expect((await Repositories.learning().currentLevel()).levelNumber, 2);

    final overview = await progress.overview();
    expect(overview.xp, xpBefore + 3 * DemoLearningRepository.lessonXp + DemoQuizRepository.quizXp);
    expect(overview.streakDays, 7);
    final activity = await progress.activity();
    expect(activity.first.title, startsWith('Level quiz'));
    expect(spy.calls, isEmpty);
  });

  test('a fresh demo learner after reset (no leaks between tests)', () async {
    await Repositories.learning().completeLesson(101);
    Repositories.resetDemo();
    final level = await Repositories.learning().currentLevel();
    expect(level.completedCount, 0);
  });

  test('demo writing check gives local feedback and saves it to history', () async {
    final writing = DemoWritingRepository(delay: Duration.zero);
    final result = await writing.submit(
        text: 'yesterday i has went to teh market in monday. i was happy', topicText: 'My weekend');
    final categories = result.issues.map((i) => i.category).toSet();
    expect(categories, containsAll(['grammar', 'spelling', 'capitalisation', 'punctuation']));
    expect(result.correctedText, 'Yesterday I have gone to the market on monday. I was happy.');
    expect(result.score, lessThan(70));
    expect(result.errorCount, greaterThan(3));
    final history = await writing.history();
    expect(history.single.topic, 'My weekend');
    expect((await writing.submission(history.single.submissionId)).text, startsWith('yesterday i has went'));
  });

  testWidgets('opening Home, a lesson, a quiz, Writing (check) and Progress makes ZERO backend calls',
      (tester) async {
    phoneSize(tester);

    // Home
    await tester.pumpWidget(themed(HomeScreen(auth: FakeAuth(), onOpenLearn: () {}, onOpenPractice: () {})));
    await pumpABit(tester);
    expect(find.textContaining('Me and my family'), findsWidgets);

    // A lesson
    await tester.pumpWidget(themed(LessonPlayerScreen(lessonId: 101, repository: Repositories.learning())));
    await pumpABit(tester);
    expect(find.text('mother'), findsOneWidget);

    // A level quiz (after finishing the level's lessons)
    await tester.runAsync(() async {
      final learning = Repositories.learning();
      for (final lesson in (await learning.currentLevel()).lessons) {
        await learning.completeLesson(lesson.lessonId);
      }
    });
    await tester.pumpWidget(themed(const QuizScreen()));
    await tester.pump();
    expect(find.textContaining('Question 1 of'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());      // leave: cancels the quiz timers
    await tester.pump();

    // Writing: write and Check (demo feedback after ~1 s)
    await tester.pumpWidget(themed(const WritingEditorScreen(topic: 'My weekend')));
    await tester.enterText(find.byType(TextField), List.filled(30, 'word').join(' '));
    await tester.pump();
    await tester.tap(find.text('Check my writing'));
    await tester.pump(const Duration(milliseconds: 1100));
    await pumpABit(tester);
    expect(find.byType(WritingResultScreen), findsOneWidget);

    // Progress (a fresh tree: the result page was pushed on the old navigator)
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(themed(const ProgressScreen()));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Streak'), findsOneWidget);
    expect(find.text('Your five skills'), findsOneWidget);

    expect(spy.calls, isEmpty, reason: 'backend calls: ${spy.calls}');
  });
}
