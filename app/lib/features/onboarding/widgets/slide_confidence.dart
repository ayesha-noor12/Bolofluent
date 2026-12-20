import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import 'onboarding_kit.dart';

/// Slide 1, "Speak English with confidence": a phone showing a mini lesson, two notification
/// cards floating over its lower third, and a symmetric cluster of learners around the mascot.
class ConfidenceSlide extends StatelessWidget {
  const ConfidenceSlide({super.key, required this.parallax, required this.button});

  static const String title = 'Speak English with confidence';
  static const String subtitle = 'Learn at your level with lessons and AI feedback — a few minutes a day.';

  /// Wraps the art so it moves slower than the text while swiping.
  final Widget Function(Widget art) parallax;
  final Widget button;

  @override
  Widget build(BuildContext context) {
    return OnbSlideFrame(
      page: 0,
      art: (zone) => parallax(ConfidenceArt(zone: zone)),
      headline: const OnbHeadline(title, index: 5),
      subtitle: const OnbSubtitle(subtitle, index: 6),
      button: button,
    );
  }
}

/// The slide-1 picture, laid out from the zone size it is given. Every position goes through
/// [onbClampInside], so nothing can land closer than 16 px to the screen edges.
class ConfidenceArt extends StatelessWidget {
  const ConfidenceArt({super.key, required this.zone});

  final Size zone;

  static const double floatAmplitude = 5;
  static const double cardShift = 28;         // card 2 sits this much to the right of card 1
  static const double cardGap = 8;
  /// The cards start below the lesson content, which fills the phone's upper 55 %.
  static const double cardsStart = 0.60;

  @override
  Widget build(BuildContext context) {
    const inset = OnbSlideFrame.edgeInset;
    final w = zone.width;
    final z = zone.height;

    // The cluster: mascot M wide in the centre, mediums 0.75 M, smalls 0.54 M, mirrored.
    // Its total width (≈ 3.24 M) must fit between the 16 px insets.
    final mascot = math.min(96.0, math.min(z * 0.22, (w / 2 - inset) / 1.62));
    final medium = mascot * 0.75;
    final small = mascot * 0.54;
    final clusterCy = z - floatAmplitude - mascot / 2;
    final clusterTop = clusterCy - mascot / 2;

    // Phone: as tall as fits above the cluster with the two cards over its lower third,
    // real phone proportions, centred, 16 px below the top of the zone.
    final cardsHeight = 2 * NoticeCard.height + cardGap;
    var phoneH = math.min((clusterTop - inset - cardsHeight) / cardsStart, z - inset - mascot / 2);
    var phoneW = phoneH * PhoneMockup.aspect;
    if (phoneW > w - 2 * inset) {
      phoneW = w - 2 * inset;
      phoneH = phoneW / PhoneMockup.aspect;
    }
    final phone = onbClampInside(Offset((w - phoneW) / 2, inset), Size(phoneW, phoneH), zone);

    // Cards: max width = screen − 64, card 2 shifted right, both inside the inset.
    final cardW = math.min(300.0, math.min(w - 64, w - inset - AppSpacing.screen - cardShift));
    final card1 = onbClampInside(
        Offset(AppSpacing.screen, phone.dy + phoneH * cardsStart), Size(cardW, NoticeCard.height), zone);
    final card2 = onbClampInside(
        Offset(AppSpacing.screen + cardShift, card1.dy + NoticeCard.height + cardGap), Size(cardW, NoticeCard.height), zone);

    // (avatar number, size, centre dx from the middle, centre dy from the cluster centre, float phase)
    final people = [
      (3, small, -(mascot * 1.35), mascot * 0.12, 0.62),
      (4, small, mascot * 1.35, mascot * 0.12, 0.12),
      (1, medium, -(mascot * 0.80), -mascot * 0.05, 0.37),
      (2, medium, mascot * 0.80, -mascot * 0.05, 0.87),
    ];

    Widget floating(int index, double phase, Size size, Offset centre, Widget child, Animation<double> t) {
      final at = onbClampInside(centre - Offset(size.width / 2, size.height / 2), size, zone, reserve: floatAmplitude);
      return Positioned(
        left: at.dx,
        top: at.dy,
        width: size.width,
        height: size.height,
        child: OnbEnter(
          index: index,
          scaleFrom: 0.6,
          curve: Curves.easeOutBack,
          child: OnbFloat(t: t, phase: phase, amplitude: floatAmplitude, child: child),
        ),
      );
    }

    return OnbLoop(
      builder: (context, t) => Stack(clipBehavior: Clip.none, children: [
        Positioned(
          left: phone.dx,
          top: phone.dy,
          width: phoneW,
          height: phoneH,
          child: const OnbEnter(rise: 60, duration: Duration(milliseconds: 700), child: PhoneMockup()),
        ),
        for (final (i, p) in people.indexed)
          floating(
            7 + i,
            p.$5,
            Size.square(p.$2),
            Offset(w / 2 + p.$3, clusterCy + p.$4),
            OnbAvatar(number: p.$1, size: p.$2, border: 3),
            t,
          ),
        floating(
          11,
          0.5,
          Size.square(mascot),
          Offset(w / 2, clusterCy),
          _MascotDisc(size: mascot),
          t,
        ),
        Positioned(
          left: card1.dx,
          top: card1.dy,
          width: cardW,
          child: const OnbEnter(
            index: 4,
            rise: 0,
            dx: -80,
            curve: Curves.easeOutBack,
            child: NoticeCard(
              icon: Icons.menu_book_rounded,
              iconBg: AppColors.primary,
              title: 'Bolo',
              text: 'Your 5-minute lesson is ready…',
            ),
          ),
        ),
        Positioned(
          left: card2.dx,
          top: card2.dy,
          width: cardW,
          child: const OnbEnter(
            index: 6,
            rise: 0,
            dx: -80,
            curve: Curves.easeOutBack,
            child: NoticeCard(
              icon: Icons.edit_rounded,
              iconBg: AppColors.navDark,
              title: 'Writing feedback',
              text: 'Score 82 · 2 small mistakes fixed…',
            ),
          ),
        ),
      ]),
    );
  }
}

/// The waving mascot on a soft lavender circle, the centre of the learner cluster.
class _MascotDisc extends StatelessWidget {
  const _MascotDisc({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF3EEFF), Color(0xFFE4DAFF)],
        ),
        boxShadow: [BoxShadow(color: OnbColors.cardShadow, blurRadius: 20, offset: Offset(0, 8))],
      ),
      child: BfImageMascot(mood: MascotMood.wave, size: size * 0.78),
    );
  }
}

/// A notification card on slide 1: fixed height, 15 / 13 px text that ellipsizes, and a deeper
/// shadow so it clearly floats above the phone.
class NoticeCard extends StatelessWidget {
  const NoticeCard({super.key, required this.icon, required this.iconBg, required this.title, required this.text});

  final IconData icon;
  final Color iconBg;
  final String title;
  final String text;

  static const double height = 64;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        boxShadow: const [BoxShadow(color: Color(0x2E3B2BD9), blurRadius: 26, offset: Offset(0, 12))],
      ),
      child: OnbSoftCard(
        padding: const EdgeInsets.fromLTRB(10, 0, 16, 0),
        child: Row(children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
            child: Icon(icon, size: 20, color: AppColors.onPrimary),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: OnbText.cardTitle.copyWith(fontSize: 15)),
                Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: OnbText.cardText.copyWith(fontSize: 13)),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}

/// A phone drawn in Flutter: dark frame, lavender screen with a mini "Daily routines" lesson in
/// the upper 55 % of the screen (the notification cards float over the lower part).
/// Drawn at a fixed design size and scaled to whatever box it gets, so it never overflows.
class PhoneMockup extends StatelessWidget {
  const PhoneMockup({super.key});

  /// Width / height of a real phone.
  static const double aspect = 0.48;
  static const Size design = Size(188, 188 / aspect);
  static const double bezel = 8;
  static const double contentShare = 0.55;

  /// The lesson title, so tests can find it.
  static const String lessonTitle = 'Daily routines';

  @override
  Widget build(BuildContext context) {
    const screenH = 188 / aspect - 2 * bezel;
    return FittedBox(
      child: SizedBox.fromSize(
        size: design,
        child: Container(
          padding: const EdgeInsets.all(bezel),
          decoration: BoxDecoration(
            color: AppColors.navDark,
            borderRadius: BorderRadius.circular(40),
            boxShadow: const [BoxShadow(color: Color(0x337C5CFC), blurRadius: 40, offset: Offset(0, 20))],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(32),
            child: DecoratedBox(
              decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
              child: Align(
                alignment: Alignment.topCenter,
                child: SizedBox(
                  height: screenH * contentShare,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Column(children: [
                      // Status bar notch.
                      Container(
                        margin: const EdgeInsets.only(top: 10),
                        width: 54,
                        height: 14,
                        decoration: BoxDecoration(color: AppColors.navDark, borderRadius: BorderRadius.circular(7)),
                      ),
                      const Spacer(),
                      const BfImageMascot(mood: MascotMood.happy, size: 84),
                      const SizedBox(height: 10),
                      Text('LESSON 3', style: AppText.overline.copyWith(fontSize: 11)),
                      const SizedBox(height: 2),
                      Text(lessonTitle, maxLines: 1, style: AppText.h3.copyWith(fontSize: 17)),
                      const SizedBox(height: 12),
                      const BfProgressBar(value: 0.6),
                      const Spacer(),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
