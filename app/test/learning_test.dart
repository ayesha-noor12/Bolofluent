import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/api_client.dart';
import 'package:app/core/motion/bf_spring_jump.dart';
import 'package:app/features/learning/data/exercise_builder.dart';
import 'package:app/features/learning/data/exercises.dart';
import 'package:app/features/learning/data/journey.dart';
import 'package:app/features/learning/data/lesson_session.dart';
import 'package:app/features/learning/data/word_bank.dart';
import 'package:app/features/learning/demo_learning_repository.dart';
import 'package:app/features/learning/screens/journey_screen.dart';
import 'package:app/features/learning/screens/lesson_player_screen.dart';
import 'package:app/features/learning/screens/level_overview_screen.dart';
import 'package:app/features/learning/screens/my_words_screen.dart';
import 'package:app/features/learning/screens/smart_review_screen.dart';

import 'test_helpers.dart';

Future<List<JourneyNode>> demoJourney([DemoLearningRepository? repo]) async {
  final r = repo ?? DemoLearningRepository();
  return buildJourney(await r.path(), await r.currentLevel());
}

void main() {
  setUp(calmMotion);      // no endless animations, no TTS in tests (UI_SPEC §10)

  group('Learning rules (demo repository)', () {
    test('Quiz unlocks only after all lessons of the level', () async {
      final repo = DemoLearningRepository();
      var current = await repo.currentLevel();
      expect(current.quizUnlocked, isFalse);
      for (final lesson in current.lessons) {
        await repo.completeLesson(lesson.lessonId);
      }
      current = await repo.currentLevel();
      expect(current.quizUnlocked, isTrue);
    });

    test('Lessons of the next level are locked', () async {
      final repo = DemoLearningRepository();
      expect(repo.lesson(201), throwsA(isA<ApiException>()));
    });
  });

  group('Journey model', () {
    test('covers A1 to C1 with a checkpoint at the end of every zone', () async {
      final nodes = await demoJourney();
      expect(nodes.first.zone, JourneyZone.a1);
      expect(nodes.last.zone, JourneyZone.c1);
      for (final zone in JourneyZone.values) {
        expect(nodes.lastWhere((n) => n.zone == zone).kind, NodeKind.checkpoint);
      }
    });

    test('the current level is followed by its quiz, locked until all lessons are done', () async {
      final repo = DemoLearningRepository();
      var nodes = await demoJourney(repo);
      final current = nodes.indexWhere((n) => n.status == NodeStatus.current);
      expect(nodes[current].title, 'Me and my family');
      expect(nodes[current + 1].kind, NodeKind.quiz);
      expect(nodes[current + 1].status, NodeStatus.locked);
      expect(currentNodeIndex(nodes), current);

      for (final id in [101, 102, 103]) {
        await repo.completeLesson(id);
      }
      nodes = await demoJourney(repo);
      expect(nodes[current + 1].status, NodeStatus.open);
      expect(currentNodeIndex(nodes), current + 1);          // "you are here" moves to the quiz
    });

    test('bands above the current one are locked', () async {
      final nodes = await demoJourney();
      expect(nodes.where((n) => n.zone == JourneyZone.b2).every((n) => n.status == NodeStatus.locked), isTrue);
    });

    test('hero tags are unique', () async {
      final nodes = await demoJourney();
      expect(nodes.map((n) => n.heroTag).toSet().length, nodes.length);
    });
  });

  group('Journey geometry', () {
    late JourneyLayout layout;

    setUp(() async {
      layout = JourneyLayout(width: 360, nodes: await demoJourney());
    });

    test('stops stay inside the screen width', () {
      for (final c in layout.centers) {
        expect(c.dx, inInclusiveRange(JourneyLayout.edge, 360 - JourneyLayout.edge));
      }
    });

    test('the road climbs: every next stop is higher up', () {
      for (var i = 1; i < layout.count; i++) {
        expect(layout.center(i).dy, lessThan(layout.center(i - 1).dy));
      }
      expect(layout.center(0).dy, closeTo(layout.height - JourneyLayout.bottomPadding, 0.001));
    });

    test('a new zone adds the banner gap', () {
      final start = List.generate(layout.count, layout.isZoneStart).indexOf(true, 1);
      final gap = layout.center(start - 1).dy - layout.center(start).dy;
      expect(gap, closeTo(JourneyLayout.spacing + JourneyLayout.zoneGap, 0.001));
    });

    test('the smooth road passes through its first and last stop', () {
      final points = [const Offset(10, 300), const Offset(200, 200), const Offset(40, 100)];
      final metric = JourneyLayout.smoothPath(points).computeMetrics().single;
      expect((metric.getTangentForOffset(0)!.position - points.first).distance, lessThan(0.01));
      expect((metric.getTangentForOffset(metric.length)!.position - points.last).distance, lessThan(0.01));
    });

    test('scroll offset is clamped to the map', () {
      expect(layout.scrollOffsetFor(0, 800), lessThanOrEqualTo(layout.height - 800));
      expect(layout.scrollOffsetFor(layout.count - 1, 800), 0);
    });
  });

  group('Mascot jump (squash and stretch)', () {
    test('starts and ends at rest on the ground', () {
      for (final t in [0.0, 1.0]) {
        final pose = JumpPose.at(t);
        expect(pose.scaleX, closeTo(1, 1e-9));
        expect(pose.scaleY, closeTo(1, 1e-9));
        expect(pose.lift, 0);
      }
    });

    test('crouch squashes, mid-air stretches and is highest', () {
      final crouch = JumpPose.at(0.075);
      expect(crouch.scaleX, greaterThan(1));
      expect(crouch.scaleY, lessThan(1));
      final top = JumpPose.at(0.5);
      expect(top.lift, closeTo(1, 0.001));
      expect(top.scaleY, greaterThan(1));
    });

    test('the arc starts and ends at the stops and rises in between', () {
      const a = Offset(0, 100);
      const b = Offset(100, 0);
      expect(JumpPose.arcPoint(a, b, 0, 50), a);
      expect(JumpPose.arcPoint(a, b, 1, 50).dx, closeTo(100, 1e-9));
      expect(JumpPose.arcPoint(a, b, 0.5, 50), const Offset(50, 0));      // 50 on the line − 50 arc
    });
  });

  group('Answer checking (all 10 templates)', () {
    test('choice styles: meaning, word, listen, gap, correct sentence', () {
      for (final style in ChoiceStyle.values) {
        final e = ChoiceExercise(style: style, prompt: 'p', options: const ['a', 'b', 'c'], answerIndex: 2);
        expect(e.check(2), isTrue, reason: style.name);
        expect(e.check(0), isFalse);
        expect(e.check(null), isFalse);
        expect(e.solution, 'c');
      }
    });

    test('type the word forgives case, spaces and one typo in longer words', () {
      const e = TypeWordExercise(meaning: 'the father of your mother', word: 'grandfather');
      expect(e.check('  Grandfather '), isTrue);
      expect(e.check('grandfathr'), isTrue);
      expect(e.isNearMiss('grandfathr'), isTrue);
      expect(e.check('grandmother'), isFalse);
      const five = TypeWordExercise(meaning: 'not old', word: 'young');
      expect(five.check('yong'), isTrue);               // 5 letters: one typo allowed
      const four = TypeWordExercise(meaning: 'higher than most', word: 'tall');
      expect(four.check('tal'), isFalse);               // 4 letters: must be exact
    });

    test('dictation ignores case and punctuation but not words', () {
      const e = DictationExercise(sentence: 'I have one brother.');
      expect(e.check('i have one brother'), isTrue);
      expect(e.check('I have a brother.'), isFalse);
    });

    test('match pairs needs every pair right', () {
      const e = MatchPairsExercise(left: ['a', 'b'], right: ['B', 'A'], pairs: {0: 1, 1: 0});
      expect(e.check(<int, int>{0: 1, 1: 0}), isTrue);
      expect(e.check(<int, int>{0: 0, 1: 1}), isFalse);
      expect(e.check(<int, int>{0: 1}), isFalse);
    });

    test('word order compares the built sentence', () {
      const e = WordOrderExercise(sentence: 'She is happy.', tiles: ['happy', 'She', 'is']);
      expect(e.check(['She', 'is', 'happy']), isTrue);
      expect(e.check(['is', 'She', 'happy']), isFalse);
    });

    test('true or false', () {
      const e = TrueFalseExercise(statement: 's', isTrue: false, explanation: 'x');
      expect(e.check(false), isTrue);
      expect(e.check(true), isFalse);
    });

    test('teach cards are never wrong', () {
      expect(const TeachCard(title: 't', body: 'b').check(null), isTrue);
    });

    test('edit distance', () {
      expect(Exercise.editDistance('kitten', 'sitting'), 3);
      expect(Exercise.editDistance('same', 'same'), 0);
    });
  });

  group('Exercise builder', () {
    test('a vocabulary lesson gives teach cards first and solvable exercises', () async {
      final lesson = await DemoLearningRepository().lesson(101);
      final steps = ExerciseBuilder(lesson).build();
      expect(steps.take(3).every((s) => s is TeachCard), isTrue);
      for (final step in steps.whereType<ChoiceExercise>()) {
        expect(step.check(step.answerIndex), isTrue);
        expect(step.options.toSet().length, step.options.length, reason: 'no duplicate options');
      }
      final order = steps.whereType<WordOrderExercise>().first;
      expect(order.check(order.sentence.replaceAll('.', '').split(' ')), isTrue);
      expect(steps.whereType<MatchPairsExercise>(), isNotEmpty);
    });

    test('a grammar lesson builds wrong sentences by swapping one word', () async {
      expect(ExerciseBuilder.corrupt('She is happy.'), 'She are happy.');
      expect(ExerciseBuilder.corrupt('They are at home.'), 'They am at home.');
      expect(ExerciseBuilder.corrupt('Hello world'), isNull);
      final lesson = await DemoLearningRepository().lesson(103);
      final steps = ExerciseBuilder(lesson).build();
      expect(steps.first, isA<TeachCard>());
      expect(steps.whereType<ChoiceExercise>().any((c) => c.style == ChoiceStyle.correctSentence), isTrue);
    });

    test('the same lesson always builds the same order', () async {
      final lesson = await DemoLearningRepository().lesson(102);
      final a = ExerciseBuilder(lesson).build().map((e) => e.solution).toList();
      final b = ExerciseBuilder(lesson).build().map((e) => e.solution).toList();
      expect(a, b);
    });
  });

  test('Lesson session: a wrong answer comes back once at the end and lowers accuracy', () {
    final one = ChoiceExercise(style: ChoiceStyle.word, prompt: '1', options: const ['a', 'b'], answerIndex: 0);
    final two = ChoiceExercise(style: ChoiceStyle.word, prompt: '2', options: const ['a', 'b'], answerIndex: 1);
    final session = LessonSession([const TeachCard(title: 't', body: 'b'), one, two]);
    expect(session.answer(null), isTrue);           // teach card
    session.next();
    expect(session.answer(1), isFalse);             // one: wrong → queued again
    session.next();
    expect(session.answer(1), isTrue);              // two: right
    expect(session.next(), isTrue);
    expect(session.current, one);                   // the retry
    expect(session.answer(0), isTrue);
    expect(session.next(), isFalse);                // finished
    expect(session.accuracy, 0.5);
    expect(session.xp, 12);
    expect(session.firstTry, {one: false, two: true});
  });

  test('Spaced repetition intervals grow and stop at 30 days', () {
    expect([for (var s = 0; s <= 6; s++) SavedWord.nextInterval(s)], [1, 2, 4, 7, 14, 30, 30]);
  });

  group('Screens', () {
    testWidgets('Journey shows the zone, the current stop and opens its sheet', (tester) async {
      phoneSize(tester);
      await tester.pumpWidget(themed(JourneyScreen(repository: DemoLearningRepository(), isTab: true)));
      await pumpABit(tester);

      expect(find.text('Village'), findsOneWidget);
      expect(find.text('Me and my family'), findsOneWidget);
      await tester.tap(find.text('Me and my family'));
      await pumpABit(tester);
      expect(find.text('You are here'), findsOneWidget);
      expect(find.text('Start level'), findsOneWidget);
    });

    testWidgets('Level overview lists lessons and keeps the quiz locked', (tester) async {
      phoneSize(tester);
      await tester.pumpWidget(themed(LevelOverviewScreen(repository: DemoLearningRepository())));
      await pumpABit(tester);

      expect(find.text('Level 1'), findsOneWidget);
      expect(find.text('Family words'), findsOneWidget);
      expect(find.text('0 of 3 lessons done'), findsOneWidget);
      final quizButton = find.text('Finish all lessons to unlock the quiz');
      await tester.scrollUntilVisible(quizButton, 200);
      expect(quizButton, findsOneWidget);
    });

    testWidgets('Lesson player: teach cards, then Check gives feedback', (tester) async {
      phoneSize(tester);
      await tester.pumpWidget(themed(LessonPlayerScreen(lessonId: 101, repository: DemoLearningRepository())));
      await pumpABit(tester);

      expect(find.text('mother'), findsOneWidget);
      for (var i = 0; i < 3; i++) {
        await tapOn(tester, 'Got it');
      }
      expect(find.text('What does this word mean?'), findsOneWidget);
      await tapOn(tester, 'your female parent');
      await tapOn(tester, 'Check');
      expect(find.byIcon(Icons.check_circle_rounded), findsWidgets);   // icon + word, never colour alone
      expect(find.text('Continue'), findsOneWidget);
    });

    testWidgets('My words lists words and filters the ones to review', (tester) async {
      phoneSize(tester);
      await tester.pumpWidget(themed(MyWordsScreen(repository: DemoWordBankRepository(delay: Duration.zero))));
      await pumpABit(tester);

      expect(find.text('10 words'), findsOneWidget);
      await tapOn(tester, 'To review');
      expect(find.text('young'), findsNothing);             // not due yet
    });

    testWidgets('Smart review with nothing due shows "All caught up"', (tester) async {
      phoneSize(tester);
      final bank = DemoWordBankRepository(delay: Duration.zero);
      final due = (await bank.words()).where((w) => w.isDue).map((w) => w.word);
      await bank.saveReview({for (final w in due) w: true});
      await tester.pumpWidget(themed(SmartReviewScreen(repository: bank)));
      await pumpABit(tester);
      expect(find.text('All caught up'), findsOneWidget);
    });

    testWidgets('Journey fits a small phone with large text', (tester) async {
      phoneSize(tester, textScale: 1.3);
      await tester.pumpWidget(themed(JourneyScreen(repository: DemoLearningRepository(), isTab: true)));
      await pumpABit(tester);
      expect(tester.takeException(), isNull);
    });
  });
}
