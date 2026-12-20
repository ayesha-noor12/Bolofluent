import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/motion/bf_pressable.dart';
import '../../../core/motion/motion_prefs.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/bf_bits.dart';
import '../../../core/widgets/bf_illustration.dart';
import '../../../core/widgets/bf_page_dots.dart';

/// Colours used only by the onboarding slides (everything else comes from AppColors).
class OnbColors {
  OnbColors._();

  static const Color buttonGlow = Color(0xFFB69CFF);    // light pooled in the button
  static const Color cardBorder = Color(0xFFF0EBFF);
  static const Color cardShadow = Color(0x1A7C5CFC);    // primary at 10 %
  static const Color buttonShadow = Color(0x4D7C5CFC);  // primary at 30 %
}

/// Text styles of the slides.
class OnbText {
  OnbText._();

  /// 34 px; the slide frame scales the whole text zone down only when it would not fit.
  static final TextStyle headline =
      AppText.h1.copyWith(fontSize: 34, height: 1.15, fontWeight: FontWeight.w700, color: AppColors.ink);
  static final TextStyle subtitle =
      AppText.bodySm.copyWith(fontSize: 16, height: 1.45, color: AppColors.inkMuted);
  static final TextStyle cardTitle = AppText.label.copyWith(fontSize: 15, color: AppColors.ink);
  static final TextStyle cardText = AppText.caption.copyWith(color: AppColors.inkMuted);
}

/// A slide's headline: centred, a heading for screen readers, rising in at [index].
class OnbHeadline extends StatelessWidget {
  const OnbHeadline(this.text, {super.key, this.index = 0});

  final String text;
  final int index;

  @override
  Widget build(BuildContext context) => OnbEnter(
        index: index,
        child: Semantics(header: true, child: Text(text, textAlign: TextAlign.center, style: OnbText.headline)),
      );
}

/// A slide's subtitle: centred, at most 3 lines.
class OnbSubtitle extends StatelessWidget {
  const OnbSubtitle(this.text, {super.key, this.index = 0});

  final String text;
  final int index;

  @override
  Widget build(BuildContext context) => OnbEnter(
        index: index,
        child: Text(text, textAlign: TextAlign.center, maxLines: 3, overflow: TextOverflow.ellipsis, style: OnbText.subtitle),
      );
}

// ---------------------------------------------------------------------------------------------
// Motion

/// Entrance for onboarding pieces: fade + 24 px rise, 70 ms apart by [index].
/// Optional extras: slide in sideways ([dx]), pop from a smaller [scaleFrom], or turn in ([turn]).
/// With "remove animations" on it is a plain, quick fade.
class OnbEnter extends StatefulWidget {
  const OnbEnter({
    super.key,
    required this.child,
    this.index = 0,
    this.delay = Duration.zero,
    this.rise = 24,
    this.dx = 0,
    this.scaleFrom = 1,
    this.turn = 0,
    this.curve = Curves.easeOutCubic,
    this.duration = const Duration(milliseconds: 520),
  });

  final Widget child;
  final int index;
  final Duration delay;
  final double rise;
  final double dx;
  final double scaleFrom;
  final double turn;          // radians of extra rotation that settles to 0
  final Curve curve;
  final Duration duration;

  static const Duration stagger = Duration(milliseconds: 70);
  static const Duration plainFade = Duration(milliseconds: 220);

  @override
  State<OnbEnter> createState() => _OnbEnterState();
}

class _OnbEnterState extends State<OnbEnter> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: widget.duration);
  Timer? _timer;
  bool _started = false;
  bool _plain = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!BfMotion.of(context)) {
      _plain = true;
      _c.duration = OnbEnter.plainFade;
      _c.forward();
      return;
    }
    final wait = widget.delay + OnbEnter.stagger * widget.index;
    if (wait == Duration.zero) {
      _c.forward();
    } else {
      _timer = Timer(wait, () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        final v = _c.value;
        final opacity = Curves.easeOut.transform(v);
        if (_plain) return Opacity(opacity: opacity, child: child);
        final c = widget.curve.transform(v);              // may overshoot 1 (easeOutBack)
        Widget out = child!;
        if (widget.scaleFrom != 1) out = Transform.scale(scale: widget.scaleFrom + (1 - widget.scaleFrom) * c, child: out);
        if (widget.turn != 0) out = Transform.rotate(angle: widget.turn * (1 - c), child: out);
        return Opacity(
          opacity: opacity.clamp(0.0, 1.0),
          child: Transform.translate(offset: Offset(widget.dx * (1 - c), widget.rise * (1 - c)), child: out),
        );
      },
    );
  }
}

/// One looping clock (0 → 1, repeating) shared by everything that floats or pulses on a slide.
/// Stopped at 0 with "remove animations" on. Wrapped in a RepaintBoundary.
class OnbLoop extends StatefulWidget {
  const OnbLoop({super.key, required this.builder, this.period = const Duration(seconds: 4)});

  final Widget Function(BuildContext context, Animation<double> t) builder;
  final Duration period;

  @override
  State<OnbLoop> createState() => _OnbLoopState();
}

class _OnbLoopState extends State<OnbLoop> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: widget.period);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (BfMotion.of(context)) {
      if (!_c.isAnimating) _c.repeat();
    } else {
      _c.stop();
      _c.value = 0;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(child: widget.builder(context, _c));
}

/// Bobs its child up and down by [amplitude] px on the shared loop [t], shifted by [phase].
class OnbFloat extends StatelessWidget {
  const OnbFloat({super.key, required this.t, required this.child, this.phase = 0, this.amplitude = 6});

  final Animation<double> t;
  final double phase;
  final double amplitude;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: t,
      child: child,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, amplitude * math.sin(2 * math.pi * (t.value + phase))),
        child: child,
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------------
// Pieces

/// The white "soft neumorphic" card: radius 26, a soft purple drop shadow, a faint white
/// highlight above it and a 1 px lavender border.
class OnbSoftCard extends StatelessWidget {
  const OnbSoftCard({super.key, required this.child, this.padding = const EdgeInsets.all(12), this.radius = 26});

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: OnbColors.cardBorder),
        boxShadow: const [
          BoxShadow(color: Color(0xE6FFFFFF), blurRadius: 10, offset: Offset(-3, -4)),   // top highlight
          BoxShadow(color: OnbColors.cardShadow, blurRadius: 24, offset: Offset(0, 10)),
        ],
      ),
      child: child,
    );
  }
}

/// A learner in the onboarding art. Shows `assets/images/avatars/avatar-0N.png` when it is
/// bundled, otherwise coloured initials on a lavender circle.
class OnbAvatar extends StatelessWidget {
  const OnbAvatar({super.key, required this.number, required this.size, this.border = 0});

  final int number;           // 1–6
  final double size;
  final double border;        // white ring, e.g. inside the slide-3 headline

  static const List<String> names = ['Ayesha K.', 'Ali R.', 'Sara M.', 'Omar F.', 'Hina Z.', 'Bilal A.'];
  static const List<Color> _ink = [
    Color(0xFF6A47F0), Color(0xFF4F6BFF), Color(0xFFD9468F), Color(0xFF1F9E8A), Color(0xFFB7791F), Color(0xFF3B2BD9),
  ];

  static String path(int number) => 'assets/images/avatars/avatar-${number.toString().padLeft(2, '0')}.png';

  @override
  Widget build(BuildContext context) {
    final i = (number - 1) % names.length;
    final inner = size - border * 2;
    final initials = Container(
      width: inner,
      height: inner,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.tintSoft, AppColors.tint],
        ),
      ),
      child: Padding(
        padding: EdgeInsets.all(inner * 0.18),
        child: FittedBox(
          child: Text(BfAvatar.initials(names[i]),
              style: AppText.label.copyWith(color: _ink[i], fontWeight: FontWeight.w800)),
        ),
      ),
    );
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(border),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: border > 0 ? AppColors.surface : null,
        boxShadow: const [BoxShadow(color: OnbColors.cardShadow, blurRadius: 14, offset: Offset(0, 6))],
      ),
      child: ClipOval(child: BfIllustration.file(path(number), size: inner, fallback: initials)),
    );
  }
}

/// The big glowing "Next" / "Get started" pill: purple gradient, a soft lighter glow pooled in its
/// lower centre, a purple shadow, and a single light sweep whenever [shimmer] changes.
class OnbGlowButton extends StatefulWidget {
  const OnbGlowButton({super.key, required this.label, required this.onPressed, this.shimmer = 0});

  final String label;
  final VoidCallback onPressed;
  final int shimmer;

  static const double height = 60;

  @override
  State<OnbGlowButton> createState() => _OnbGlowButtonState();
}

class _OnbGlowButtonState extends State<OnbGlowButton> with SingleTickerProviderStateMixin {
  late final AnimationController _sweep =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _play();
  }

  @override
  void didUpdateWidget(OnbGlowButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.shimmer != widget.shimmer) _play();
  }

  void _play() {
    if (BfMotion.of(context)) _sweep.forward(from: 0);
  }

  @override
  void dispose() {
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.label,
      excludeSemantics: true,
      child: BfPressable(
        onTap: widget.onPressed,
        child: Container(
          constraints: const BoxConstraints(minHeight: OnbGlowButton.height),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            boxShadow: const [BoxShadow(color: OnbColors.buttonShadow, blurRadius: 30, offset: Offset(0, 12))],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: Stack(alignment: Alignment.center, children: [
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [AppColors.primaryLight, AppColors.primaryPressed],
                    ),
                  ),
                ),
              ),
              // Lighter light pooled in the lower centre.
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment(0, 1.35),
                      radius: 1.1,
                      colors: [Color(0xCCB69CFF), Color(0x00B69CFF)],
                    ),
                  ),
                ),
              ),
              // One light sweep.
              Positioned.fill(
                child: RepaintBoundary(
                  child: AnimatedBuilder(
                    animation: _sweep,
                    builder: (context, _) {
                      if (!_sweep.isAnimating) return const SizedBox.shrink();
                      final x = -1.6 + 3.2 * Curves.easeInOut.transform(_sweep.value);
                      return DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment(x - 0.5, -1),
                            end: Alignment(x + 0.5, 1),
                            colors: const [Color(0x00FFFFFF), Color(0x55FFFFFF), Color(0x00FFFFFF)],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: Text(
                    widget.label,
                    key: ValueKey(widget.label),
                    textAlign: TextAlign.center,
                    style: AppText.button.copyWith(color: AppColors.onPrimary, fontSize: 17, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------------
// Layout

/// One onboarding slide, sized from the space it gets (LayoutBuilder), never from fixed pixels:
///
///  * the illustration zone on top is [artFraction] of the safe height (at most [artMaxHeight])
///    and the art is built for that exact zone size;
///  * then [headline] and [subtitle] ([titleGap] apart), any [extras], with EQUAL flexible gaps
///    (Spacer) above the headline, below the subtitle and between the extras, down to the dots;
///  * the page dots sit [dotsGap] above the button, and the full-width button sits
///    [buttonBottom] above the safe area: the same place on every slide;
///  * if the text zone would not fit (small phone, large text) it is scaled down as one piece,
///    so nothing ever overflows. Side margins are 24 px.
class OnbSlideFrame extends StatelessWidget {
  const OnbSlideFrame({
    super.key,
    required this.page,
    required this.art,
    required this.headline,
    required this.subtitle,
    required this.button,
    this.extras = const [],
    this.pageCount = 3,
    this.artFraction = 0.58,
    this.artMaxHeight = double.infinity,
  });

  final int page;
  final int pageCount;
  final Widget Function(Size zone) art;
  final Widget headline;
  final Widget subtitle;
  final List<Widget> extras;
  final Widget button;
  final double artFraction;
  final double artMaxHeight;

  /// The smallest flexible gap; each also gets an equal share of the spare height.
  static const double minGap = 8;
  static const double titleGap = 18;
  static const double dotsGap = 20;
  static const double buttonBottom = 24;

  /// Nothing in the art may come closer than this to the screen edges.
  static const double edgeInset = 16;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: LayoutBuilder(builder: (context, box) {
        final zone = Size(box.maxWidth, math.min(box.maxHeight * artFraction, artMaxHeight));
        return Column(children: [
          SizedBox.fromSize(
            size: zone,
            // The art is decoration: its words are part of the picture, so no text scaling inside.
            child: ExcludeSemantics(
              child: MediaQuery(
                data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
                child: art(zone),
              ),
            ),
          ),
          Expanded(
            child: _EvenColumn(children: [
              Column(mainAxisSize: MainAxisSize.min, children: [headline, const SizedBox(height: titleGap), subtitle]),
              ...extras,
            ]),
          ),
          // Its own node, so "Page 1 of 3" is not merged into the text above it.
          Semantics(container: true, child: BfPageDots(count: pageCount, active: page)),
          const SizedBox(height: dotsGap),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
            child: SizedBox(width: double.infinity, height: OnbGlowButton.height, child: button),
          ),
          const SizedBox(height: buttonBottom),
        ]);
      }),
    );
  }
}

/// Safety clamp for art laid out from the screen size: moves a box of [size] placed at [at] so it
/// stays inside [zone], at least [OnbSlideFrame.edgeInset] from its left, right and top edges,
/// with [reserve] extra room above and below (e.g. for a gentle float).
Offset onbClampInside(Offset at, Size size, Size zone, {double reserve = 0}) {
  const inset = OnbSlideFrame.edgeInset;
  final maxX = math.max(inset, zone.width - inset - size.width);
  final minY = inset + reserve;
  final maxY = math.max(minY, zone.height - reserve - size.height);
  return Offset(at.dx.clamp(inset, maxX), at.dy.clamp(minY, maxY));
}

/// Children with equal gaps before, between and after them ([OnbSlideFrame.minGap] + an equal
/// share of the spare height each). Taller than its box → scaled down to fit (FittedBox).
class _EvenColumn extends StatelessWidget {
  const _EvenColumn({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    const gap = [SizedBox(height: OnbSlideFrame.minGap), Spacer()];
    return LayoutBuilder(builder: (context, box) {
      return FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: box.maxWidth, maxWidth: box.maxWidth, minHeight: box.maxHeight),
          // Exactly the box height when the content fits (the spare height goes to the Spacers);
          // its natural height when it does not (Spacers get 0 and FittedBox shrinks it).
          child: IntrinsicHeight(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
              child: Column(children: [
                for (final child in children) ...[...gap, child],
                ...gap,
              ]),
            ),
          ),
        ),
      );
    });
  }
}

/// Fits art drawn at a fixed design size into the zone it gets (never larger than designed).
class OnbArtBox extends StatelessWidget {
  const OnbArtBox({super.key, required this.design, required this.child, this.alignment = Alignment.center});

  final Size design;
  final Widget child;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: alignment,
      child: SizedBox.fromSize(size: design, child: child),
    );
  }
}
