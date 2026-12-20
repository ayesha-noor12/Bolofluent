import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/features/peers/data/peer_models.dart';
import 'package:app/features/peers/data/peer_repository.dart';
import 'package:app/features/peers/screens/blocked_users_screen.dart';
import 'package:app/features/peers/screens/match_found_screen.dart';
import 'package:app/features/peers/screens/matching_screen.dart';
import 'package:app/features/peers/screens/peers_screen.dart';
import 'test_helpers.dart';

const _sara = PeerUser(id: 'p1', name: 'Sara Malik', band: 'B1', city: 'Lahore', rating: 4.8, sessions: 23);

DemoPeerRepository _repo() => DemoPeerRepository(delay: Duration.zero, matchDelay: Duration.zero, now: DateTime(2026, 12, 15));

PeerMatch _match() => PeerMatch(
      sessionId: 's1',
      partner: _sara,
      preferences: PeerPreferences(scenario: DemoPeerRepository.scenarioList.first),
      sharedGoal: 'Both of you want to sound confident.',
    );

void main() {
  setUp(calmMotion);

  group('Peer data', () {
    test('session stats count only my messages and words', () {
      final stats = PeerSessionStats.from(_match(), const Duration(minutes: 4), const [
        PeerMessage(fromMe: false, text: 'Tell me about yourself.'),
        PeerMessage(fromMe: true, text: 'I am a student  of computer science.'),
        PeerMessage(fromMe: true, text: 'Thanks!'),
      ]);
      expect(stats.myMessages, 2);
      expect(stats.myWords, 8);
    });

    test('the skill report knows its overall, strongest and weakest skill', () {
      const r = PeerSkillReport(
        scores: {'Fluency': 70, 'Grammar': 60, 'Vocabulary': 80, 'Interaction': 75, 'Confidence': 65},
        tips: [],
        highlight: '',
      );
      expect(r.overall, 70);
      expect(r.strongest, 'Vocabulary');
      expect(r.weakest, 'Grammar');
    });

    test('preferences swap roles', () {
      final p = PeerPreferences(scenario: DemoPeerRepository.scenarioList.first);
      expect(p.myRole, 'Candidate');
      expect(p.partnerRole, 'Interviewer');
      final swapped = p.copyWith(myRoleIndex: 1, minutes: 15);
      expect(swapped.myRole, 'Interviewer');
      expect(swapped.minutes, 15);
      expect(swapped.level, PartnerLevel.same);
    });

    test('nobody one level up is online (cold start); blocked people are never matched', () async {
      final repo = _repo();
      final scenario = DemoPeerRepository.scenarioList.first;
      expect(await repo.findMatch(PeerPreferences(scenario: scenario, level: PartnerLevel.higher)), isNull);

      final first = await repo.findMatch(PeerPreferences(scenario: scenario));
      expect(first, isNotNull);
      await repo.block(first!.partner);
      expect((await repo.blocked()).map((u) => u.id), contains(first.partner.id));
      for (var i = 0; i < 5; i++) {
        final next = await repo.findMatch(PeerPreferences(scenario: scenario));
        expect(next!.partner.id, isNot(first.partner.id));
      }
      await repo.unblock(first.partner.id);
      expect(await repo.blocked(), isEmpty);
    });

    test('the partner runs out of lines and a report is added to history', () async {
      final repo = _repo();
      final match = _match();
      var turn = 0;
      while (await repo.partnerReply(match, turn, 'hello') != null) {
        turn++;
      }
      expect(turn, greaterThan(0));
      final before = (await repo.history()).length;
      await repo.skillReport(PeerSessionStats.from(match, const Duration(minutes: 5), const []));
      expect((await repo.history()).length, before + 1);
    });
  });

  group('Peer screens', () {
    testWidgets('first time: the safety rules must be accepted before choosing a role-play', (tester) async {
      phoneSize(tester);
      await tester.pumpWidget(themed(PeersScreen(repository: _repo())));
      await pumpABit(tester);
      expect(find.text('Practise with a real learner'), findsOneWidget);

      await tapOn(tester, 'Find a partner');
      expect(find.text('Safe practice for everyone'), findsOneWidget);
      await tester.tap(find.text('I agree'));
      await pumpABit(tester);
      expect(find.text('Safe practice for everyone'), findsOneWidget);    // disabled until the switch is on

      await tester.tap(find.byType(Switch));
      await pumpABit(tester);
      await tester.tap(find.text('I agree'));
      await pumpABit(tester);
      await pumpABit(tester);
      expect(find.text('Choose a role-play'), findsOneWidget);
      expect(find.text('Job interview'), findsOneWidget);
    });

    testWidgets('no partner one level up shows the cold-start screen', (tester) async {
      phoneSize(tester);
      final prefs = PeerPreferences(scenario: DemoPeerRepository.scenarioList.first, level: PartnerLevel.higher);
      await tester.pumpWidget(themed(MatchingScreen(preferences: prefs, repository: _repo())));
      await pumpABit(tester);
      await pumpABit(tester);
      expect(find.text('No one is free right now'), findsOneWidget);
      expect(find.text('Practise with AI instead'), findsOneWidget);
      expect(find.text('Try any level'), findsOneWidget);
    });

    testWidgets('match → chat → end → rate → 5-skill report', (tester) async {
      phoneSize(tester);
      final repo = _repo();
      await tester.pumpWidget(themed(MatchFoundScreen(match: _match(), repository: repo)));
      await pumpABit(tester);
      expect(find.text('You matched with Sara!'), findsOneWidget);

      await tapOn(tester, 'Start talking');
      await pumpABit(tester);
      expect(find.textContaining('Could you tell me a little about yourself'), findsOneWidget);
      expect(find.text('Introduce yourself in two sentences.'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'I am a computer science student.');
      await tester.tap(find.byTooltip('Send'));
      await pumpABit(tester);
      expect(find.text('I am a computer science student.'), findsOneWidget);
      expect(find.textContaining('That sounds great'), findsOneWidget);
      expect(find.text('Talk about a problem you solved.'), findsOneWidget);    // next conversation card

      await tester.tap(find.byTooltip('Safety and options'));
      await pumpABit(tester);
      await tester.tap(find.text('End talk').last);
      await pumpABit(tester);
      await tester.tap(find.text('End talk').last);                           // confirm in the sheet
      await pumpABit(tester);
      await pumpABit(tester);
      expect(find.text('Nice talk with Sara!'), findsOneWidget);

      await tapOn(tester, 'Rate Sara');
      await pumpABit(tester);
      expect(find.text('How was talking with Sara?'), findsOneWidget);
      await tester.tap(find.byTooltip('4 stars'));
      await pumpABit(tester);
      expect(find.text('Great'), findsOneWidget);
      await tapOn(tester, 'Send rating');
      await pumpABit(tester);
      await pumpABit(tester);
      expect(find.text('Your talk report'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Highlight'), 200, scrollable: find.byType(Scrollable).first);
      expect(find.text('Highlight'), findsOneWidget);
    });

    testWidgets('blocked users: empty state, then unblock asks first', (tester) async {
      phoneSize(tester);
      final repo = _repo();
      await tester.pumpWidget(themed(BlockedUsersScreen(repository: repo)));
      await pumpABit(tester);
      expect(find.text('No one is blocked'), findsOneWidget);

      await tester.runAsync(() => repo.block(_sara));
      await tester.pumpWidget(themed(BlockedUsersScreen(key: UniqueKey(), repository: repo)));
      await pumpABit(tester);
      expect(find.text('Sara Malik'), findsOneWidget);
      await tester.tap(find.text('Unblock'));
      await pumpABit(tester);
      expect(find.text('Unblock Sara Malik?'), findsOneWidget);
      await tester.tap(find.text('Unblock').last);
      await pumpABit(tester);
      await pumpABit(tester);
      expect(find.text('No one is blocked'), findsOneWidget);
    });
  });
}
