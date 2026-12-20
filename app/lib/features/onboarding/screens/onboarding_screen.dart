import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../data/onboarding_store.dart';
import '../widgets/onboarding_kit.dart';
import '../widgets/slide_confidence.dart';
import '../widgets/slide_people.dart';
import '../widgets/slide_plan.dart';

/// Onboarding (first launch only): three slides on white with a soft lavender wash at the top.
/// Each slide fills the screen evenly (see [OnbSlideFrame]) and ends with its page dots and a
/// glowing Next / Get started button; Skip sits top right.
/// Skip or "Get started" remembers that this phone has seen it and calls [onDone]
/// (AuthGate then shows Log in).
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.store, required this.onDone});

  final OnboardingStore store;
  final VoidCallback onDone;

  static const int slideCount = 3;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pages = PageController();
  int _page = 0;

  bool get _last => _page == OnboardingScreen.slideCount - 1;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await widget.store.markSeen();
    widget.onDone();
  }

  void _next() {
    if (_last) {
      _finish();
      return;
    }
    _pages.nextPage(duration: AppMotion.slow, curve: AppMotion.standard);
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Stack(children: [
          Positioned.fill(
            child: LayoutBuilder(builder: (context, box) {
              return PageView(
                controller: _pages,
                onPageChanged: (page) => setState(() => _page = page),
                children: [
                  for (var i = 0; i < OnboardingScreen.slideCount; i++)
                    // Each slide clips its own art, so slow-moving layers never show on the next one.
                    ClipRect(child: _slide(i, (art) => _parallax(art, i * box.maxWidth))),
                ],
              );
            }),
          ),
          // Skip, top right (hidden on the last slide, where the button already finishes).
          Positioned(
            top: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(0, AppSpacing.xs, AppSpacing.sm, 0),
                child: AnimatedOpacity(
                  opacity: _last ? 0 : 1,
                  duration: AppMotion.fast,
                  child: IgnorePointer(
                    ignoring: _last,
                    child: TextButton(
                      onPressed: _finish,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.inkMuted,
                        minimumSize: const Size(48, 48),
                        textStyle: AppText.label.copyWith(fontSize: 15),
                      ),
                      child: const Text('Skip'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _slide(int i, Widget Function(Widget) parallax) {
    final last = i == OnboardingScreen.slideCount - 1;
    final button = OnbGlowButton(label: last ? 'Get started' : 'Next', onPressed: _next);
    return switch (i) {
      0 => ConfidenceSlide(parallax: parallax, button: button),
      1 => PlanSlide(parallax: parallax, button: button),
      _ => PeopleSlide(parallax: parallax, button: button),
    };
  }

  /// The art moves at 30 % of the swipe speed less than the text: it trails behind, for depth.
  Widget _parallax(Widget art, double origin) => BfParallax(
        controller: _pages,
        axis: Axis.horizontal,
        origin: origin,
        factor: AppMotion.parallaxFar,
        child: art,
      );
}
