import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/widgets.dart';
import 'onboarding_kit.dart';

/// Slide 2, "Set up Bolo Fluent": the mascot in a big white circle with pulse rings, four skill
/// circles flying out into an arc, and the three setup steps.
class PlanSlide extends StatelessWidget {
  const PlanSlide({super.key, required this.parallax, required this.button});

  static const String title = 'Set up Bolo Fluent';
  static const String subtitle = 'Just three steps to your personal English plan.';
  static const String note = 'You can change your goals anytime';

  static const List<(String, String)> steps = [
    ('Find your level', 'A short placement test, about 10 minutes'),
    ('Learn and practise', 'Lessons, writing, speaking and pronunciation'),
    ('Talk with real learners', 'Safe role-play chats with feedback'),
  ];

  final Widget Function(Widget art) parallax;
  final Widget button;

  /// This slide carries the three step cards as content, so its picture zone is smaller than the
  /// 58 % of the other slides (the cards need the room); still a share of the height, never pixels.
  static const double artFraction = 0.30;

  @override
  Widget build(BuildContext context) {
    return OnbSlideFrame(
      page: 1,
      artFraction: artFraction,
      // The big circle and its arc, centred in the zone (horizontally and vertically).
      art: (zone) => parallax(const OnbArtBox(design: Size(360, 250), child: _Art())),
      headline: const OnbHeadline(title, index: 3),
      subtitle: const OnbSubtitle(subtitle, index: 4),
      extras: [
        const _StepsPanel(),
        OnbEnter(
          index: 9,
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Icon(Icons.info_outline_rounded, size: 16, color: AppColors.inkMuted),
            const SizedBox(width: AppSpacing.xxs),
            Flexible(child: Text(note, textAlign: TextAlign.center, style: OnbText.cardText)),
          ]),
        ),
      ],
      button: button,
    );
  }
}

/// The three steps: equal-height cards (72 px, grown with the text size), 12 px apart, as wide
/// as the screen minus the 24 px margins.
class _StepsPanel extends StatelessWidget {
  const _StepsPanel();

  static const double cardHeight = 72;
  static const double cardGap = 12;

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.textScalerOf(context).scale(cardHeight);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: OnbColors.cardBorder),
        boxShadow: const [BoxShadow(color: OnbColors.cardShadow, blurRadius: 30, offset: Offset(0, 14))],
      ),
      child: Column(children: [
        for (final (i, step) in PlanSlide.steps.indexed) ...[
          if (i > 0) const SizedBox(height: cardGap),
          OnbEnter(
            index: 5 + i,
            child: SizedBox(height: height, child: _StepCard(number: i + 1, title: step.$1, text: step.$2)),
          ),
        ],
      ]),
    );
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({required this.number, required this.title, required this.text});

  final int number;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return OnbSoftCard(
      padding: const EdgeInsets.fromLTRB(10, 6, 16, 6),
      child: Row(children: [
        Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: const BoxDecoration(color: AppColors.ink, shape: BoxShape.circle),
          child: Text('$number', style: OnbText.cardTitle.copyWith(color: AppColors.onPrimary, fontSize: 15)),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: OnbText.cardTitle),
            Text(text, maxLines: 2, overflow: TextOverflow.ellipsis, style: OnbText.cardText),
          ]),
        ),
      ]),
    );
  }
}

class _Art extends StatelessWidget {
  const _Art();

  static const Offset center = Offset(180, 125);
  static const double big = 130;

  /// Icon, centre and size of the small circles; the outer two fade out to the sides.
  static const List<(IconData, Offset, double, double)> _circles = [
    (Icons.menu_book_outlined, Offset(70, 88), 62, 1),
    (Icons.edit_outlined, Offset(290, 88), 58, 1),
    (Icons.mic_none_rounded, Offset(22, 170), 36, 0.55),
    (Icons.chat_bubble_outline_rounded, Offset(338, 170), 36, 0.55),
  ];

  @override
  Widget build(BuildContext context) {
    return Stack(clipBehavior: Clip.none, children: [
      // Slow pulse rings behind the big circle.
      Positioned.fill(
        child: OnbLoop(
          period: const Duration(milliseconds: 3200),
          builder: (context, t) => AnimatedBuilder(
            animation: t,
            builder: (context, _) => CustomPaint(painter: _RingsPainter(t.value, center, big)),
          ),
        ),
      ),
      for (final (i, c) in _circles.indexed)
        Positioned(
          left: c.$2.dx - c.$3 / 2,
          top: c.$2.dy - c.$3 / 2,
          child: OnbEnter(
            index: 2 + i,
            dx: center.dx - c.$2.dx,             // start at the big circle, fly out to the arc
            rise: center.dy - c.$2.dy,
            scaleFrom: 0.3,
            curve: Curves.easeOutBack,
            duration: const Duration(milliseconds: 650),
            child: Opacity(opacity: c.$4, child: _WhiteCircle(size: c.$3, child: Icon(c.$1, size: c.$3 * 0.42, color: AppColors.accent))),
          ),
        ),
      Positioned(
        left: center.dx - big / 2,
        top: center.dy - big / 2,
        child: const OnbEnter(
          scaleFrom: 0.5,
          rise: 0,
          curve: Curves.easeOutBack,
          duration: Duration(milliseconds: 600),
          child: _WhiteCircle(size: big, child: BfImageMascot(mood: MascotMood.happy, size: 96)),
        ),
      ),
    ]);
  }
}

class _WhiteCircle extends StatelessWidget {
  const _WhiteCircle({required this.size, required this.child});

  final double size;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.surface,
        shape: BoxShape.circle,
        border: Border.all(color: OnbColors.cardBorder),
        boxShadow: [BoxShadow(color: OnbColors.cardShadow, blurRadius: size * 0.22, offset: Offset(0, size * 0.08))],
      ),
      child: child,
    );
  }
}

/// Two soft rings that grow out of the big circle and fade, half a loop apart.
class _RingsPainter extends CustomPainter {
  _RingsPainter(this.t, this.center, this.base);

  final double t;
  final Offset center;
  final double base;

  @override
  void paint(Canvas canvas, Size size) {
    for (final shift in const [0.0, 0.5]) {
      final p = (t + shift) % 1;
      final r = base / 2 + 70 * p;
      final fade = 1 - p;
      canvas.drawCircle(center, r, Paint()..color = AppColors.tintSoft.withValues(alpha: 0.7 * fade));
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = AppColors.tint.withValues(alpha: 0.8 * fade),
      );
    }
  }

  @override
  bool shouldRepaint(_RingsPainter old) => old.t != t;
}
