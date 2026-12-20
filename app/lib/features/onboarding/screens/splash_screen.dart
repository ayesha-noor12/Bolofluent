import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/motion/motion_prefs.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/bf_assets.dart';

/// The splash: on a dark lavender background, one icon morphs at the exact centre of the screen
/// and tells the app's story — chat → speak → peers → brand — then becomes the logo.
///
/// One master controller (2.6 s) drives everything through Intervals:
///   0.00–0.30  the background fades in from black; the glow circle springs 0.6 → 1.0
///   0.30–0.80  ICON 1, chat: a speech bubble draws itself, then pops once
///   0.80–1.30  MORPH → ICON 2, speak: the bubble becomes a microphone; sound waves grow and pulse
///   1.30–1.80  MORPH → ICON 3, peers: the waves fold into two chat bubbles that bounce in turn
///   1.80–2.30  REVEAL: the bubbles merge, the glow expands and fades, the logo un-blurs in
///              (one light haptic), then one sheen sweeps across it
///   2.30–2.60  hold: the logo breathes; the glows keep drifting (their own loop)
/// Exit: once the timeline has finished AND [ready] has completed, the logo grows to 1.04 and
/// fades (350 ms) while [onFinished] lets AuthGate cross-fade to the next screen.
/// With "remove animations" on, the logo fades in (300 ms) over a still background.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.ready, this.onFinished});

  /// AuthGate's start-up check. The splash never leaves before it has completed.
  final Future<void>? ready;

  /// Called once, when both the timeline and [ready] have finished.
  final VoidCallback? onFinished;

  static const Duration timeline = Duration(milliseconds: 2600);
  static const Duration exitTime = Duration(milliseconds: 350);
  static const Duration stillFade = Duration(milliseconds: 300);
  static const Duration precacheLimit = Duration(milliseconds: 600);

  static const String name = 'Bolo Fluent';

  /// The splash background colour; the native Android launch screen uses the same, so there is
  /// no white flash before Flutter draws.
  static const Color backgroundTop = Color(0xFF120D24);

  /// The logo for dark backgrounds, used as it is.
  static const String lightLogo = 'assets/brand/logo_light.png';

  /// Other logo files, tinted white for the dark background (in order of preference).
  static const List<String> tintedLogos = ['assets/brand/logo.png', 'assets/brand/logo_wordmark.png'];

  /// The logo to show and whether it needs the white tint; null when no logo file is bundled.
  static ({String path, bool tint})? logo() {
    if (BfAssets.has(lightLogo) == true) return (path: lightLogo, tint: false);
    for (final path in tintedLogos) {
      if (BfAssets.has(path) == true) return (path: path, tint: true);
    }
    // Asset list unknown (not preloaded): try the light logo; a load error shows the text.
    return BfAssets.has(lightLogo) == null ? (path: lightLogo, tint: false) : null;
  }

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  late final AnimationController _master = AnimationController(vsync: this, duration: SplashScreen.timeline);
  /// The glows' loop (48 s = a whole number of 12 s and 16 s turns); also paces the breathing.
  late final AnimationController _glow = AnimationController(vsync: this, duration: const Duration(seconds: 48));
  late final AnimationController _exit = AnimationController(vsync: this, duration: SplashScreen.exitTime);

  final ({String path, bool tint})? _logo = SplashScreen.logo();
  bool _still = false;
  bool _started = false;
  bool _buzzed = false;
  bool _ready = false;
  bool _finished = false;

  static const double _total = 2.6;
  static const double _logoAt = 1.80;

  @override
  void initState() {
    super.initState();
    _master.addListener(_onTick);
    _master.addStatusListener((status) {
      if (status == AnimationStatus.completed) _maybeFinish();
    });
    final ready = widget.ready;
    if (ready == null) {
      _ready = true;
    } else {
      ready.then((_) {}, onError: (Object _) {}).whenComplete(() {
        _ready = true;
        _maybeFinish();
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _still = !BfMotion.of(context);
    if (_still) {
      _master.duration = SplashScreen.stillFade;      // just the logo, faded in
      _master.forward();
      return;
    }
    _glow.repeat();
    _precache().whenComplete(() {
      if (mounted) _master.forward();
    });
  }

  /// Loads the logo before the sequence starts, so it never pops in late (never waits too long).
  Future<void> _precache() {
    final logo = _logo;
    if (logo == null) return Future<void>.value();
    return precacheImage(AssetImage(logo.path), context, onError: (error, stack) {})
        .timeout(SplashScreen.precacheLimit, onTimeout: () {})
        .catchError((Object _) {});
  }

  void _onTick() {
    if (_still || _buzzed || _master.value * _total < _logoAt) return;
    _buzzed = true;                                  // the logo appears: one light haptic
    unawaited(HapticFeedback.lightImpact().catchError((Object _) {}));
  }

  void _maybeFinish() {
    if (!mounted || !_ready || !_master.isCompleted || _finished) return;
    _finished = true;
    // The logo grows and fades while AuthGate cross-fades this screen out.
    if (!_still) _exit.forward();
    widget.onFinished?.call();
  }

  @override
  void dispose() {
    _master.dispose();
    _glow.dispose();
    _exit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: SplashScreen.backgroundTop,
        body: LayoutBuilder(builder: (context, box) {
          final screen = box.biggest;
          return Stack(fit: StackFit.expand, children: [
            RepaintBoundary(
              child: AnimatedBuilder(
                animation: _glow,
                builder: (context, _) => CustomPaint(painter: _BackgroundPainter(_glow.value * 48)),
              ),
            ),
            // Black veil lifting in the first 0.3 s.
            IgnorePointer(
              child: AnimatedBuilder(
                animation: _master,
                builder: (context, _) {
                  final veil = _still ? 0.0 : 1 - Curves.easeInOutCubic.transform(_t(0, 0.30));
                  return veil <= 0 ? const SizedBox.shrink() : ColoredBox(color: Colors.black.withValues(alpha: veil));
                },
              ),
            ),
            if (!_still)
              RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _master,
                  builder: (context, _) => CustomPaint(
                    painter: _IconStagePainter(seconds: _master.value * _total, circle: _circleSize(screen)),
                  ),
                ),
              ),
            Center(
              child: AnimatedBuilder(
                animation: Listenable.merge([_master, _glow, _exit]),
                builder: (context, child) => _logoFrame(child!),
                child: RepaintBoundary(child: _Logo(logo: _logo, width: screen.width * 0.6)),
              ),
            ),
          ]);
        }),
      ),
    );
  }

  /// The glow circle: ~120 px, smaller on narrow phones.
  static double _circleSize(Size screen) => math.min(120.0, math.min(screen.width, screen.height) * 0.32);

  /// Progress of the timeline between two seconds marks (0–1).
  double _t(double from, double to) => ((_master.value * _total - from) / (to - from)).clamp(0.0, 1.0);

  Widget _logoFrame(Widget logo) {
    final exit = Curves.easeInOutCubic.transform(_exit.value);
    if (_still) return Opacity(opacity: Curves.easeOut.transform(_master.value), child: logo);

    final appear = Curves.easeInOutCubic.transform(_t(_logoAt, 2.30));
    if (appear <= 0) return const SizedBox.shrink();
    final hold = _t(2.30, 2.60);
    final breath = 1 + 0.01 * hold * (1 - math.cos(2 * math.pi * (_glow.value * 48) / 3));   // 1.00–1.02
    final scale = (0.92 + 0.08 * appear) * breath * (1 + 0.04 * exit);
    final blur = 8 * (1 - appear);
    final sheen = _t(2.05, 2.45);

    var out = logo;
    if (sheen > 0 && sheen < 1) {
      final x = -1.6 + 3.2 * Curves.easeInOutCubic.transform(sheen);
      out = ShaderMask(
        blendMode: BlendMode.srcATop,
        shaderCallback: (rect) => LinearGradient(
          begin: Alignment(x - 0.45, -1),
          end: Alignment(x + 0.45, 1),
          colors: const [Color(0x00FFFFFF), Color(0x66FFFFFF), Color(0x00FFFFFF)],
        ).createShader(rect),
        child: out,
      );
    }
    if (blur > 0.05) out = ImageFiltered(imageFilter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur), child: out);
    return Opacity(
      opacity: (appear * (1 - exit)).clamp(0.0, 1.0),
      child: Transform.scale(scale: scale, child: out),
    );
  }
}

/// The logo image as supplied (logo_light.png), another logo file tinted white, or the name.
class _Logo extends StatelessWidget {
  const _Logo({required this.logo, required this.width});

  final ({String path, bool tint})? logo;
  final double width;

  @override
  Widget build(BuildContext context) {
    final fallback = SizedBox(
      width: width,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          SplashScreen.name,
          maxLines: 1,
          style: const TextStyle(fontFamily: AppText.font, fontSize: 40, fontWeight: FontWeight.w700, color: Colors.white),
        ),
      ),
    );
    final chosen = logo;
    if (chosen == null) return fallback;
    final image = Image.asset(
      chosen.path,
      width: width,
      fit: BoxFit.contain,
      semanticLabel: SplashScreen.name,
      gaplessPlayback: true,
      errorBuilder: (context, error, stack) => fallback,
    );
    if (!chosen.tint) return image;
    return ColorFiltered(colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn), child: image);
  }
}

/// Dark lavender gradient (top-left → bottom-right) with two big soft glows drifting behind the
/// centre on 12 s and 16 s loops. Radial gradients fading to nothing look like heavy blur.
class _BackgroundPainter extends CustomPainter {
  _BackgroundPainter(this.seconds);

  final double seconds;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [SplashScreen.backgroundTop, Color(0xFF1E1640), Color(0xFF2E2066)],
        ).createShader(rect),
    );
    final c = size.center(Offset.zero);
    final longest = size.longestSide;
    for (final (colour, alpha, period, radius, phase) in const [
      (Color(0xFF7C5CFC), 0.30, 12.0, 0.55, 0.0),
      (Color(0xFFB9A6FF), 0.18, 16.0, 0.45, 2.1),
    ]) {
      final a = 2 * math.pi * seconds / period + phase;
      final centre = c + Offset(math.sin(a) * size.width * 0.12, math.cos(a * 0.75) * size.height * 0.08);
      final r = radius * longest;
      canvas.drawCircle(
        centre,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [colour.withValues(alpha: alpha), colour.withValues(alpha: alpha * 0.4), colour.withValues(alpha: 0)],
            stops: const [0, 0.45, 1],
          ).createShader(Rect.fromCircle(center: centre, radius: r)),
      );
    }
  }

  @override
  bool shouldRepaint(_BackgroundPainter old) => old.seconds != seconds;
}

/// The glow circle and the morphing icon, all drawn around the exact centre of the screen.
class _IconStagePainter extends CustomPainter {
  _IconStagePainter({required this.seconds, required this.circle});

  final double seconds;
  final double circle;     // glow circle diameter

  static const Color _lilac = Color(0xFFB9A6FF);

  double _p(double from, double to, [Curve curve = Curves.easeInOutCubic]) =>
      curve.transform(((seconds - from) / (to - from)).clamp(0.0, 1.0));

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final s = seconds;
    final icon = circle * 0.47;                      // ~56 px

    // Glow circle: springs in, then expands and fades for the reveal.
    final springIn = 0.6 + 0.4 * _p(0, 0.30, Curves.easeOutBack);
    final reveal = _p(1.80, 2.30);
    final circleScale = springIn * (1 + 0.6 * reveal);
    final circleAlpha = 1 - reveal;
    if (circleAlpha > 0) {
      final r = circle / 2 * circleScale;
      canvas.drawCircle(
        c,
        r * 1.15,
        Paint()
          ..color = const Color(0xFF9B7BFF).withValues(alpha: 0.45 * circleAlpha)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 22),
      );
      canvas.drawCircle(c, r, Paint()..color = const Color(0xFF7C5CFC).withValues(alpha: 0.25 * circleAlpha));
    }

    // ICON 1 — chat bubble: draws 0.30–0.65, pops 0.65–0.80, morphs out 0.80–1.05.
    final morph1 = _p(0.80, 1.05);
    if (s >= 0.30 && morph1 < 1) {
      final draw = _p(0.30, 0.65);
      final pop = 1 + 0.08 * math.sin(math.pi * _p(0.65, 0.80, Curves.linear));
      _withTransform(canvas, c, icon, scale: pop * (1 - 0.3 * morph1), turn: -0.15 * morph1, () {
        _strokePartial(canvas, _chatBubble(icon), draw, _stroke(1 - morph1));
      });
    }

    // ICON 2 — microphone: morphs in 0.80–1.05, waves grow 0.95–1.20 and pulse 1.20–1.30,
    // everything folds away 1.30–1.55.
    final morph2 = _p(1.30, 1.55);
    if (morph1 > 0 && morph2 < 1) {
      final inScale = 0.7 + 0.3 * morph1;
      _withTransform(canvas, c, icon, scale: inScale * (1 - 0.3 * morph2), turn: 0.15 * (1 - morph1), () {
        final paint = _stroke(morph1 * (1 - morph2));
        canvas.drawPath(_microphone(icon), paint);
        final pulse = 1 + 0.06 * math.sin(math.pi * _p(1.20, 1.30, Curves.linear));
        for (var i = 0; i < 3; i++) {
          final grow = _p(0.95 + 0.08 * i, 1.11 + 0.08 * i);
          if (grow <= 0) continue;
          final fold = 1 - 0.7 * morph2;           // the waves fold in towards the centre
          final radius = icon * (0.34 + 0.12 * i) * pulse * fold;
          final sweep = 0.9 * grow;
          final arcPaint = _stroke(grow * (1 - morph2) * (1 - 0.2 * i));
          final centre = Offset(icon / 2, icon * 0.38);
          final rect = Rect.fromCircle(center: centre, radius: radius);
          canvas.drawArc(rect, -sweep / 2, sweep, false, arcPaint);
          canvas.drawArc(rect, math.pi - sweep / 2, sweep, false, arcPaint);
        }
      });
    }

    // ICON 3 — two overlapping chat bubbles: morph in 1.30–1.55, bounce in turn 1.55–1.80,
    // merge into the centre and fade 1.80–2.05.
    final merge = _p(1.80, 2.05);
    if (morph2 > 0 && merge < 1) {
      final inScale = 0.7 + 0.3 * morph2;
      final alpha = morph2 * (1 - merge);
      final bounceBig = 1 + 0.10 * math.sin(math.pi * _p(1.55, 1.67, Curves.linear));
      final bounceSmall = 1 + 0.12 * math.sin(math.pi * _p(1.67, 1.80, Curves.linear));
      _withTransform(canvas, c, icon, scale: inScale * (1 - 0.7 * merge), turn: 0.12 * (1 - morph2), () {
        final mid = Offset(icon / 2, icon / 2);
        // Bubble centres slide into the middle as they merge.
        final big = Offset.lerp(Offset(icon * 0.40, icon * 0.40), mid, merge)!;
        final small = Offset.lerp(Offset(icon * 0.68, icon * 0.66), mid, merge)!;
        _filledBubble(canvas, big, Size(icon * 0.66, icon * 0.48) * bounceBig, Colors.white.withValues(alpha: alpha), tailLeft: true);
        _filledBubble(canvas, small, Size(icon * 0.46, icon * 0.34) * bounceSmall, _lilac.withValues(alpha: alpha), tailLeft: false);
      });
    }
  }

  Paint _stroke(double alpha) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 4
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..color = Colors.white.withValues(alpha: alpha.clamp(0.0, 1.0));

  /// Draws [paintIcon] in an [icon]-sized box centred on [c], scaled and turned about its centre.
  void _withTransform(Canvas canvas, Offset c, double icon, VoidCallback paintIcon,
      {required double scale, required double turn}) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(turn);
    canvas.scale(scale);
    canvas.translate(-icon / 2, -icon / 2);
    paintIcon();
    canvas.restore();
  }

  /// Strokes the first [t] (0–1) of [path]'s total length, contour after contour.
  void _strokePartial(Canvas canvas, Path path, double t, Paint paint) {
    if (t <= 0) return;
    final metrics = path.computeMetrics().toList();
    final total = metrics.fold<double>(0, (sum, m) => sum + m.length);
    var left = total * t;
    for (final m in metrics) {
      if (left <= 0) break;
      canvas.drawPath(m.extractPath(0, math.min(left, m.length)), paint);
      left -= m.length;
    }
  }

  Path _chatBubble(double u) {
    final body = RRect.fromLTRBR(u * 0.08, u * 0.12, u * 0.92, u * 0.70, Radius.circular(u * 0.2));
    return Path()
      ..addRRect(body)
      ..moveTo(u * 0.30, u * 0.70)
      ..lineTo(u * 0.22, u * 0.90)
      ..lineTo(u * 0.46, u * 0.70);
  }

  Path _microphone(double u) {
    final capsule = RRect.fromLTRBR(u * 0.38, u * 0.10, u * 0.62, u * 0.58, Radius.circular(u * 0.12));
    final holder = Rect.fromCircle(center: Offset(u * 0.5, u * 0.44), radius: u * 0.22);
    return Path()
      ..addRRect(capsule)
      ..addArc(holder, 0.15, math.pi - 0.3)
      ..moveTo(u * 0.5, u * 0.66)
      ..lineTo(u * 0.5, u * 0.82)
      ..moveTo(u * 0.38, u * 0.82)
      ..lineTo(u * 0.62, u * 0.82);
  }

  void _filledBubble(Canvas canvas, Offset centre, Size size, Color colour, {required bool tailLeft}) {
    final rect = Rect.fromCenter(center: centre, width: size.width, height: size.height);
    final tailX = tailLeft ? rect.left + size.width * 0.26 : rect.right - size.width * 0.26;
    final dir = tailLeft ? -1 : 1;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(size.height * 0.4)))
      ..moveTo(tailX - size.width * 0.10, rect.bottom - 1)
      ..lineTo(tailX + dir * size.width * 0.06, rect.bottom + size.height * 0.28)
      ..lineTo(tailX + size.width * 0.10, rect.bottom - 1)
      ..close();
    canvas.drawPath(path, Paint()..color = colour);
  }

  @override
  bool shouldRepaint(_IconStagePainter old) => old.seconds != seconds || old.circle != circle;
}
