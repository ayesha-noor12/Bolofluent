import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/widgets.dart';
import 'onboarding_kit.dart';

/// Slide 3, "Practise with real people": a fanned stack of chat cards filling the top, then a
/// centred headline with four learners floating around its corners, and the subtitle.
class PeopleSlide extends StatelessWidget {
  const PeopleSlide({super.key, required this.parallax, required this.button});

  static const String spokenTitle = 'Practise with real learners every day';
  static const String subtitle =
      'Role-play interviews, classrooms and customer conversations — and get a report on five skills after every chat.';

  final Widget Function(Widget art) parallax;
  final Widget button;

  static const double artFraction = 0.45;
  static const double cardsTop = 24;           // below the safe area
  static const double cardsBottom = 16;
  /// The zone is only as tall as the card stack needs: no empty band above it.
  static const double artMaxHeight = cardsTop + ChatStack.height + cardsBottom;

  @override
  Widget build(BuildContext context) {
    return OnbSlideFrame(
      page: 2,
      artFraction: artFraction,
      artMaxHeight: artMaxHeight,
      art: (zone) => parallax(Padding(
        padding: const EdgeInsets.only(top: cardsTop, bottom: cardsBottom),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(width: zone.width, height: ChatStack.height, child: ChatStack(width: zone.width)),
          ),
        ),
      )),
      headline: const _FacesHeadline(),
      subtitle: const OnbSubtitle(subtitle, index: 4),
      button: button,
    );
  }
}

/// The headline in plain centred lines, with two learners floating at its left corners and two
/// at its right corners (mirrored). The text keeps a side padding wider than the faces, so they
/// never cover a letter; a word too long for the line makes the font smaller instead of breaking.
class _FacesHeadline extends StatelessWidget {
  const _FacesHeadline();

  static const double upper = 50;
  static const double lower = 44;
  static const double overlap = 0.3;            // how far a face sticks out past the text block
  /// The faces start at the 16 px screen inset: 8 px into the 24 px side margin.
  static const double side = OnbSlideFrame.edgeInset - AppSpacing.screen;
  /// Text side padding: clear of the widest face (+4 px).
  static const double textPad = side + upper + 4;

  /// (avatar number, size, left side?, upper?, float phase)
  static const List<(int, double, bool, bool, double)> _faces = [
    (3, upper, true, true, 0.0),
    (4, lower, true, false, 0.5),
    (5, upper, false, true, 0.25),
    (6, lower, false, false, 0.75),
  ];

  TextStyle _fitted(BuildContext context) {
    final style = OnbText.headline;
    final scaler = MediaQuery.textScalerOf(context);
    final room = MediaQuery.sizeOf(context).width - 2 * AppSpacing.screen - 2 * textPad;
    var longest = 0.0;
    for (final word in PeopleSlide.spokenTitle.split(' ')) {
      final painter = TextPainter(
        text: TextSpan(text: word, style: style),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout();
      longest = math.max(longest, painter.width);
      painter.dispose();
    }
    if (room <= 0 || longest <= room) return style;
    return style.copyWith(fontSize: style.fontSize! * room / longest * 0.98);
  }

  @override
  Widget build(BuildContext context) {
    return OnbLoop(
      builder: (context, t) => SizedBox(
        width: double.infinity,
        child: Stack(alignment: Alignment.topCenter, clipBehavior: Clip.none, children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: textPad),
            child: OnbEnter(
              child: Semantics(
                header: true,
                child: Text(PeopleSlide.spokenTitle, textAlign: TextAlign.center, style: _fitted(context)),
              ),
            ),
          ),
          for (final (i, f) in _faces.indexed)
            Positioned(
              left: f.$3 ? side : null,
              right: f.$3 ? null : side,
              top: f.$4 ? -f.$2 * overlap : null,
              bottom: f.$4 ? null : -f.$2 * overlap,
              child: OnbEnter(
                index: 2 + i,
                rise: 0,
                scaleFrom: 0.4,
                curve: Curves.easeOutBack,
                child: OnbFloat(
                  t: t,
                  phase: f.$5,
                  amplitude: 4,
                  child: ExcludeSemantics(child: OnbAvatar(number: f.$1, size: f.$2, border: 3)),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}

/// Three tilted chat cards, each the screen width − 48, overlapping by 14 px, centred with small
/// alternating offsets that are clamped inside the 16 px screen inset.
class ChatStack extends StatelessWidget {
  const ChatStack({super.key, required this.width});

  final double width;

  static const double overlap = 14;
  static const double height = 3 * ChatCard.height - 2 * overlap;

  /// Who, what, sideways offset and tilt (degrees) of each card.
  static const List<(int?, String, String, double, double)> _cards = [
    (1, 'Ayesha K.', 'Great job in our interview practice!', -4, -2),
    (2, 'Ali R.', 'Want to practise ordering at a café?', 4, 2),
    (null, 'Bolo · AI coach', 'Your pronunciation improved by 12% this week', -4, -3),
  ];

  @override
  Widget build(BuildContext context) {
    final cardW = width - 2 * AppSpacing.screen;
    return Stack(clipBehavior: Clip.none, children: [
      for (final (i, c) in _cards.indexed)
        Builder(builder: (context) {
          final top = i * (ChatCard.height - overlap);
          final left = onbClampInside(
            Offset((width - cardW) / 2 + c.$4, 0),
            Size(cardW, ChatCard.height),
            Size(width, double.infinity),
          ).dx;
          return Positioned(
            left: left,
            top: top,
            width: cardW,
            height: ChatCard.height,
            child: OnbEnter(
              index: 5 + i,
              rise: 90,
              turn: (i.isEven ? 1 : -1) * 0.12,
              curve: Curves.easeOutCubic,
              duration: const Duration(milliseconds: 650),
              child: Transform.rotate(
                angle: c.$5 * math.pi / 180,
                child: ChatCard(avatar: c.$1, name: c.$2, text: c.$3),
              ),
            ),
          );
        }),
    ]);
  }
}

/// One chat card: 52 px avatar, name 17 px, message 15 px (2 lines), padding 18, radius 26.
class ChatCard extends StatelessWidget {
  const ChatCard({super.key, required this.avatar, required this.name, required this.text});

  final int? avatar;          // null = the AI coach (the mascot)
  final String name;
  final String text;

  static const double height = 104;           // ≥ the 84 px minimum; fits name + 2 lines
  static const double avatarSize = 52;

  @override
  Widget build(BuildContext context) {
    final number = avatar;
    return OnbSoftCard(
      padding: const EdgeInsets.all(18),
      radius: 26,
      child: Row(children: [
        if (number != null)
          OnbAvatar(number: number, size: avatarSize)
        else
          Container(
            width: avatarSize,
            height: avatarSize,
            alignment: Alignment.center,
            decoration: const BoxDecoration(gradient: AppColors.primaryGradient, shape: BoxShape.circle),
            child: const BfImageMascot(mood: MascotMood.happy, size: 42),
          ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: OnbText.cardTitle.copyWith(fontSize: 17, fontWeight: FontWeight.w600, height: 1.25)),
            Text(text,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: OnbText.cardText.copyWith(fontSize: 15, height: 1.35, color: AppColors.inkMuted)),
          ]),
        ),
      ]),
    );
  }
}
