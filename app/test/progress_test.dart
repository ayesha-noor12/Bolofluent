import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/api_client.dart';
import 'package:app/core/constants/skills.dart';
import 'package:app/core/widgets/widgets.dart';
import 'package:app/features/progress/data/demo_progress_repository.dart';
import 'package:app/features/progress/data/progress_models.dart';
import 'package:app/features/progress/screens/progress_screen.dart';
import 'package:app/features/progress/screens/skill_detail_screen.dart';
import 'package:app/features/shell/task_router.dart';
import 'test_helpers.dart';

DemoProgressRepository _repo() => DemoProgressRepository(delay: Duration.zero, now: () => DateTime(2026, 12, 15, 10));

void main() {
  setUp(calmMotion);

  group('Chart geometry', () {
    const c = Offset(100, 100);

    test('radar axis 0 points up, then goes clockwise', () {
      final top = RadarGeometry.point(c, 50, 0, 4, 1);
      expect(top.dx, closeTo(100, 0.001));
      expect(top.dy, closeTo(50, 0.001));
      final right = RadarGeometry.point(c, 50, 1, 4, 1);
      expect(right.dx, closeTo(150, 0.001));
      expect(right.dy, closeTo(100, 0.001));
    });

    test('radar values are clamped to 0..1', () {
      expect(RadarGeometry.point(c, 50, 0, 5, 0), c);
      final over = RadarGeometry.point(c, 50, 0, 5, 2);
      expect(over.dy, closeTo(50, 0.001));
    });

    test('line chart: first point left, last point right, 100 at the top', () {
      const size = Size(200, 100);
      expect(LineChartPainter.pointFor(0, 0, 5, size), const Offset(0, 100));
      expect(LineChartPainter.pointFor(4, 100, 5, size), const Offset(200, 0));
      expect(LineChartPainter.pointFor(0, 50, 1, size), const Offset(100, 50));
    });
  });

  group('Progress helpers', () {
    test('time ago', () {
      final now = DateTime(2026, 12, 15, 12);
      expect(timeAgo(now, now), 'Just now');
      expect(timeAgo(now.subtract(const Duration(minutes: 5)), now), '5 min ago');
      expect(timeAgo(now.subtract(const Duration(hours: 3)), now), '3 h ago');
      expect(timeAgo(now.subtract(const Duration(hours: 30)), now), 'Yesterday');
      expect(timeAgo(now.subtract(const Duration(days: 4)), now), '4 days ago');
    });

    test('every skill opens a matching practice', () {
      expect(taskForSkill(Skill.vocabulary), TaskKind.review);
      expect(taskForSkill(Skill.grammar), TaskKind.lesson);
      expect(taskForSkill(Skill.writing), TaskKind.writing);
      expect(taskForSkill(Skill.speaking), TaskKind.speaking);
      expect(taskForSkill(Skill.pronunciation), TaskKind.pronunciation);
    });

    test('network and session errors are recognised', () {
      expect(classifyError(ApiException('Cannot reach the server. Check your connection and try again.')), BfProblem.offline);
      expect(classifyError(ApiException('Your session has ended. Please log in again.')), BfProblem.sessionExpired);
      expect(classifyError(ApiException('Please check what you typed.')), BfProblem.other);
      expect(classifyError(StateError('x')), BfProblem.other);
    });
  });

  group('Progress screens', () {
    testWidgets('the tab shows stats, the skill radar and shortcuts', (tester) async {
      phoneSize(tester);
      await tester.pumpWidget(themed(ProgressScreen(repository: _repo())));
      await pumpABit(tester);
      expect(find.text('Your three skills'), findsOneWidget);
      expect(find.byType(BfRadarChart), findsOneWidget);
      expect(find.text('Streak'), findsOneWidget);    // stat card label
      // The daily-goal ring moved here from Home; it sits lower on the page.
      await tester.scrollUntilVisible(find.text('DAILY GOAL'), 200, scrollable: find.byType(Scrollable).first);
      expect(find.text('DAILY GOAL'), findsOneWidget);

      await tapOn(tester, 'Weak points');
      await pumpABit(tester);
      expect(find.text('Past simple vs present perfect'), findsOneWidget);
      expect(find.text('Practise this'), findsWidgets);
    });

    testWidgets('each shortcut opens its screen', (tester) async {
      phoneSize(tester);
      await tester.pumpWidget(themed(ProgressScreen(repository: _repo())));
      await pumpABit(tester);
      final expected = {
        'My plan': 'Do these today',
        'Achievements': '2 of 6 badges earned',
        'Challenges': 'Weekly river',
        'Leaderboard': 'You (you)',
        'Certificates': 'A2 Market Town complete',
      };
      for (final entry in expected.entries) {
        await tapOn(tester, entry.key);
        await pumpABit(tester);
        expect(find.text(entry.value), findsOneWidget, reason: entry.key);
        await tester.tap(find.byType(BfBackButton));
        await pumpABit(tester);
      }
    });

    testWidgets('skill detail shows the trend, strengths and focus', (tester) async {
      phoneSize(tester);
      await tester.pumpWidget(themed(SkillDetailScreen(skill: Skill.grammar, repository: _repo())));
      await pumpABit(tester);
      expect(find.text('Grammar'), findsOneWidget);
      expect(find.byType(BfLineChart), findsOneWidget);
      expect(find.text('Focus next'), findsOneWidget);
      expect(find.text('Prepositions of time'), findsOneWidget);
      expect(find.text('Continue my lessons'), findsOneWidget);
    });

    testWidgets('ticking a task in the plan updates the counter', (tester) async {
      phoneSize(tester);
      await tester.pumpWidget(themed(ProgressScreen(repository: _repo())));
      await pumpABit(tester);
      await tapOn(tester, 'My plan');
      await pumpABit(tester);
      expect(find.text('1/4'), findsOneWidget);
      await tester.tap(find.byTooltip('Mark as done').first);
      await pumpABit(tester);
      await pumpABit(tester);
      expect(find.text('2/4'), findsOneWidget);
    });

    testWidgets('BfFutureView shows the no-internet state for network errors', (tester) async {
      phoneSize(tester);
      await tester.pumpWidget(themed(Scaffold(
        body: BfFutureView<int>(
          // Fails lazily (one tick later), after FutureBuilder has subscribed, like a real request.
          future: Future<int>.delayed(Duration.zero,
              () => throw ApiException('Cannot reach the server. Check your connection and try again.')),
          onRetry: () {},
          builder: (_, __) => const SizedBox(),
        ),
      )));
      await pumpABit(tester);
      expect(find.text('No internet'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
    });
  });
}
