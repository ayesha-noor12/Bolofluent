import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/widgets/widgets.dart';
import 'package:app/features/auth/screens/auth_gate.dart';
import 'package:app/features/auth/screens/login_screen.dart';
import 'package:app/features/auth/screens/register_screen.dart';
import 'package:app/features/onboarding/data/onboarding_store.dart';
import 'package:app/features/onboarding/screens/onboarding_screen.dart';
import 'package:app/features/onboarding/widgets/onboarding_kit.dart';
import 'package:app/features/onboarding/widgets/slide_confidence.dart';
import 'package:app/features/onboarding/widgets/slide_people.dart';
import 'package:app/features/onboarding/widgets/slide_plan.dart';

import 'fake_auth.dart';
import 'test_helpers.dart';

/// Stands in for AuthGate's logged-out branch (the real one needs Supabase): it uses the same
/// [AuthGate.loggedOutScreen], so onboarding until it is done, then Log in.
class _Host extends StatefulWidget {
  const _Host(this.store, {this.seen = false});
  final MemoryOnboardingStore store;
  final bool seen;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  late bool _seen = widget.seen;

  @override
  Widget build(BuildContext context) => AuthGate.loggedOutScreen(
        onboardingSeen: _seen,
        store: widget.store,
        onDone: () => setState(() => _seen = true),
        auth: FakeAuth(),
      );
}

Future<MemoryOnboardingStore> openOnboarding(WidgetTester tester, {double textScale = 1, Size? screen}) async {
  phoneSize(tester, textScale: textScale);
  if (screen != null) tester.view.physicalSize = screen * 3;      // devicePixelRatio is 3
  final store = MemoryOnboardingStore();
  await tester.pumpWidget(themed(_Host(store)));
  await pumpABit(tester);
  return store;
}

Future<void> next(WidgetTester tester) async {
  await tester.tap(find.text('Next'));
  await pumpABit(tester);       // the page slides
  await pumpABit(tester);       // and the new slide fades in
}

Finder get slide3Headline => find.text(PeopleSlide.spokenTitle);

Size screenOf(WidgetTester tester) => tester.view.physicalSize / tester.view.devicePixelRatio;

/// Every widget found by [finder] lies fully inside the screen, [inset] px from its edges.
void expectOnScreen(WidgetTester tester, Finder finder, String what, {double inset = 0}) {
  final screen = (Offset.zero & screenOf(tester)).deflate(inset).inflate(0.5);
  final found = finder.evaluate().toList();
  expect(found, isNotEmpty, reason: '$what is shown');
  for (var i = 0; i < found.length; i++) {
    final rect = tester.getRect(finder.at(i));
    expect(screen.contains(rect.topLeft) && screen.contains(rect.bottomRight), isTrue,
        reason: '$what #$i at $rect must be inside $screen');
  }
}

/// The main button is the full-width pill: screen width − 48, 60 high, 24 px above the bottom.
void expectFullWidthButton(WidgetTester tester, String label) {
  final screen = screenOf(tester);
  final button = tester.getRect(find.byType(OnbGlowButton));
  expect(find.descendant(of: find.byType(OnbGlowButton), matching: find.text(label)), findsOneWidget);
  expect(button.width, closeTo(screen.width - 48, 0.5), reason: '$label width');
  expect(button.height, closeTo(OnbGlowButton.height, 0.5));
  expect(button.bottom, closeTo(screen.height - 24, 0.5), reason: '$label sits 24 px above the bottom');
  final dots = tester.getRect(find.byType(BfPageDots));
  expect(button.top - dots.bottom, closeTo(20, 0.5), reason: 'dots 20 px above the button');
}

void main() {
  setUp(calmMotion);      // BfMascot.animate = false, no loops, no TTS (UI_SPEC §10)

  testWidgets('three slides with their headlines; Next moves forward to Get started', (tester) async {
    await openOnboarding(tester);
    expect(OnboardingScreen.slideCount, 3);
    expect(find.text(ConfidenceSlide.title), findsOneWidget);
    expect(find.text(ConfidenceSlide.subtitle), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
    expect(find.bySemanticsLabel('Page 1 of 3'), findsOneWidget);

    await next(tester);
    expect(find.text(PlanSlide.title), findsOneWidget);
    expect(find.bySemanticsLabel('Page 2 of 3'), findsOneWidget);
    for (final step in PlanSlide.steps) {
      expect(find.text(step.$1), findsOneWidget);
    }
    expect(find.text(PlanSlide.note), findsOneWidget);

    await next(tester);
    expect(slide3Headline, findsOneWidget);
    expect(find.bySemanticsLabel('Page 3 of 3'), findsOneWidget);
    expect(find.text('Get started'), findsOneWidget);
    expect(find.text('Next'), findsNothing);
    expect(find.text('Ali R.'), findsOneWidget);
  });

  testWidgets('slide 3 has no Google / Apple / Email buttons', (tester) async {
    await openOnboarding(tester);
    await next(tester);
    await next(tester);
    expect(slide3Headline, findsOneWidget);
    expect(find.byTooltip('Continue with Google'), findsNothing);
    expect(find.byTooltip('Continue with Apple'), findsNothing);
    expect(find.byTooltip('Continue with email'), findsNothing);
    expect(find.byIcon(Icons.apple), findsNothing);
    expect(find.byIcon(Icons.mail_outline_rounded), findsNothing);
  });

  testWidgets('swiping changes slides too', (tester) async {
    await openOnboarding(tester);
    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
    await pumpABit(tester);
    expect(find.text(PlanSlide.title), findsOneWidget);
  });

  testWidgets('Skip remembers the slides were seen and opens Log in', (tester) async {
    final store = await openOnboarding(tester);
    await tester.tap(find.text('Skip'));
    await pumpABit(tester);
    expect(store.wasSeen, isTrue);
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(OnboardingScreen), findsNothing);
  });

  testWidgets('Skip on slide 2 opens Log in too', (tester) async {
    final store = await openOnboarding(tester);
    await next(tester);
    await tester.tap(find.text('Skip'));
    await pumpABit(tester);
    expect(store.wasSeen, isTrue);
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('Get started on the last slide opens Log in; Log in links to Sign up', (tester) async {
    final store = await openOnboarding(tester);
    await next(tester);
    await next(tester);
    await tester.tap(find.text('Get started'));
    await pumpABit(tester);
    expect(store.wasSeen, isTrue);
    expect(find.byType(LoginScreen), findsOneWidget);

    await tester.ensureVisible(find.text('Sign up'));
    await tester.pump();                            // let the scroll lay out before tapping
    await tester.tap(find.text('Sign up'));
    await pumpABit(tester);
    expect(find.byType(RegisterScreen), findsOneWidget);
  });

  testWidgets('a later logged-out start (onboarding already seen) shows Log in directly', (tester) async {
    phoneSize(tester);
    final store = MemoryOnboardingStore();
    await store.markSeen();
    final seen = await store.seen();
    expect(seen, isTrue);
    await tester.pumpWidget(themed(_Host(store, seen: seen)));
    await pumpABit(tester);
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(OnboardingScreen), findsNothing);
  });

  test('the Welcome screen no longer exists anywhere in the app', () {
    final declaring = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .where((f) => f.readAsStringSync().contains(RegExp(r'\bWelcomeScreen\b')))
        .map((f) => f.path)
        .toList();
    expect(declaring, isEmpty);
  });

  testWidgets('missing avatar pictures fall back to initials', (tester) async {
    await openOnboarding(tester);
    await next(tester);
    await next(tester);
    expect(find.text('AK'), findsWidgets);                 // Ayesha K. in the headline and the chat card
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('with "remove animations" on nothing keeps looping', (tester) async {
    await openOnboarding(tester);
    expect(tester.hasRunningAnimations, isFalse);
  });

  for (final (screen, scale) in const [(Size(360, 780), 1.0), (Size(320, 640), 1.3)]) {
    final name = '${screen.width.toInt()}×${screen.height.toInt()} at text scale $scale';

    testWidgets('$name: every slide fits, everything drawn is 16 px inside the screen', (tester) async {
      const inset = 16.0;
      await openOnboarding(tester, screen: screen, textScale: scale);
      expect(tester.takeException(), isNull, reason: 'slide 1');
      expectOnScreen(tester, find.byType(PhoneMockup), 'the phone mockup', inset: inset);
      expect(find.byType(NoticeCard), findsNWidgets(2));
      expectOnScreen(tester, find.byType(NoticeCard), 'a notification card', inset: inset);
      expect(find.byType(OnbAvatar), findsNWidgets(4));
      expectOnScreen(tester, find.byType(OnbAvatar), 'a learner avatar', inset: inset);
      expectOnScreen(tester, find.byType(BfImageMascot), 'a mascot', inset: inset);
      expectOnScreen(tester, find.text(ConfidenceSlide.title), 'the slide-1 headline');
      expectFullWidthButton(tester, 'Next');

      // The phone keeps a real phone's shape and sits centred.
      final phone = tester.getRect(find.byType(PhoneMockup));
      expect(phone.width / phone.height, closeTo(PhoneMockup.aspect, 0.01));
      expect(phone.center.dx, closeTo(screen.width / 2, 0.5));
      // The cards float over the phone's lower part, never over the lesson title.
      final lessonTitle = tester.getRect(find.text(PhoneMockup.lessonTitle));
      for (var i = 0; i < 2; i++) {
        final card = tester.getRect(find.byType(NoticeCard).at(i));
        expect(card.overlaps(lessonTitle), isFalse, reason: 'card #$i covers the lesson title');
        expect(card.top, greaterThan(lessonTitle.bottom));
        expect(card.width, lessThanOrEqualTo(screen.width - 64 + 0.5));
      }
      // The cluster is mirrored around the centre.
      final avatars = [for (var i = 0; i < 4; i++) tester.getRect(find.byType(OnbAvatar).at(i))];
      expect(avatars[0].center.dx + avatars[1].center.dx, closeTo(screen.width, 1));
      expect(avatars[2].center.dx + avatars[3].center.dx, closeTo(screen.width, 1));

      await next(tester);
      expect(tester.takeException(), isNull, reason: 'slide 2');
      expectOnScreen(tester, find.text(PlanSlide.title), 'the slide-2 headline');
      expectOnScreen(tester, find.text(PlanSlide.note), 'the slide-2 note');
      expectFullWidthButton(tester, 'Next');

      await next(tester);
      expect(tester.takeException(), isNull, reason: 'slide 3');
      expect(find.byType(ChatCard), findsNWidgets(3));
      expectOnScreen(tester, find.byType(ChatCard), 'a chat card', inset: inset);
      expectOnScreen(tester, find.byType(OnbAvatar), 'a learner avatar', inset: inset);
      expectOnScreen(tester, slide3Headline, 'the slide-3 headline');
      expectFullWidthButton(tester, 'Get started');

      // The headline is centred and has no faces inside the text.
      final headline = tester.getRect(slide3Headline);
      expect(headline.center.dx, closeTo(screen.width / 2, 2));
      expect(find.descendant(of: slide3Headline, matching: find.byType(OnbAvatar)), findsNothing);
      expect(find.byType(WidgetSpan), findsNothing);
    });
  }

  testWidgets('slide 3: four faces float around the headline without covering it', (tester) async {
    await openOnboarding(tester, screen: const Size(360, 780));
    await next(tester);
    await next(tester);
    final headline = tester.getRect(slide3Headline);
    final all = find.byType(OnbAvatar);
    final around = [
      for (var i = 0; i < all.evaluate().length; i++)
        if (all.at(i).evaluate().single.findAncestorWidgetOfExactType<ChatCard>() == null) tester.getRect(all.at(i)),
    ];
    expect(around, hasLength(4));
    for (final face in around) {
      // Each face sits beside the text box, never over the letters.
      expect(face.right <= headline.left + 0.5 || face.left >= headline.right - 0.5, isTrue, reason: '$face vs $headline');
    }
    // Mirrored: two on the left, two on the right.
    expect(around.where((r) => r.center.dx < 180), hasLength(2));
    expect(around.where((r) => r.center.dx > 180), hasLength(2));
  });

  testWidgets('on a roomy phone the headline keeps its full 34 px with an 18 px gap to the subtitle', (tester) async {
    // Tall enough that even the test font (every glyph a full square, far wider than the real
    // font) fits without the text zone being scaled down.
    await openOnboarding(tester, screen: const Size(412, 960));
    final headline = tester.widget<Text>(find.text(ConfidenceSlide.title));
    expect(headline.style?.fontSize, 34);
    final title = tester.getRect(find.text(ConfidenceSlide.title));
    final sub = tester.getRect(find.text(ConfidenceSlide.subtitle));
    expect(sub.top - title.bottom, closeTo(18, 0.5));       // not scaled: the gap is exactly 18
    // Equal flexible space above the headline and below the subtitle.
    final phoneZoneBottom = 960 * 0.58;
    final dots = tester.getRect(find.byType(BfPageDots));
    expect(title.top - phoneZoneBottom, closeTo(dots.top - sub.bottom, 1));
  });

  testWidgets('with motion on, the slides animate without errors', (tester) async {
    BfMotion.enabled = true;
    BfMascot.animate = false;
    await openOnboarding(tester);
    await tester.pump(const Duration(seconds: 2));
    await next(tester);
    await tester.pump(const Duration(seconds: 2));
    await next(tester);
    await tester.pump(const Duration(seconds: 2));
    expect(slide3Headline, findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
