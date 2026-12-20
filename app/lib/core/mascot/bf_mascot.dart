
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_motion.dart';

enum MascotMood { idle, wave, lookAtField, coverEyes, thinking, happy, sad, celebrate, sleep }

/// Code-drawn mascot: the fallback of [BfImageMascot] when no mascot PNG is bundled.
/// Screens use BfImageMascot and only choose a mood and a size.
class BfMascot extends StatefulWidget {
  const BfMascot({super.key, this.mood = MascotMood.idle, this.size = 120, this.lookX = 0});

  final MascotMood mood;
  final double size;
  final double lookX;            // -1 (left) … 1 (right); used by lookAtField

  /// Tests set this to false: no endless animations, so pumpAndSettle can finish.
  static bool animate = true;

  @override
  State<BfMascot> createState() => _BfMascotState();
}

class _BfMascotState extends State<BfMascot> with TickerProviderStateMixin {
  late final AnimationController _breath;
  late final AnimationController _blink;
  late final AnimationController _action;

  final _random = math.Random();
  Timer? _blinkTimer;
  late MascotMood _shown = widget.mood;    // what is drawn now (one-shots fall back to idle)
  bool _still = false;                      // reduce motion or tests → no movement
  bool _started = false;

  static bool _isOneShot(MascotMood mood) => const {
        MascotMood.wave,
        MascotMood.happy,
        MascotMood.sad,
        MascotMood.celebrate,
      }.contains(mood);

  @override
  void initState() {
    super.initState();
    _breath = AnimationController(vsync: this, duration: const Duration(seconds: 3));
    _blink = AnimationController(vsync: this, duration: AppMotion.instant);
    _action = AnimationController(vsync: this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // DESIGN_SYSTEM §8.4 rule 6: respect the phone's "remove animations" setting
    final still = !BfMascot.animate || (MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    if (!_started || still != _still) {
      _still = still;
      _started = true;
      _applyMotionSetting();
      _play(widget.mood);
    }
  }

  @override
  void didUpdateWidget(BfMascot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.mood != oldWidget.mood) _play(widget.mood);
  }

  @override
  void dispose() {
    _blinkTimer?.cancel();
    _breath.dispose();
    _blink.dispose();
    _action.dispose();
    super.dispose();
  }

  void _applyMotionSetting() {
    if (_still) {
      _breath.stop();
      _breath.value = 0;
      _blinkTimer?.cancel();
    } else {
      if (!_breath.isAnimating) _breath.repeat(reverse: true);   // breathe in and out forever
      _scheduleBlink();
    }
  }

  /// Blink at a random moment 3–6 s from now, then schedule the next one.
  void _scheduleBlink() {
    _blinkTimer?.cancel();
    _blinkTimer = Timer(Duration(milliseconds: 3000 + _random.nextInt(3000)), () async {
      if (!mounted) return;
      await _blink.forward();
      if (!mounted) return;
      await _blink.reverse();
      if (mounted) _scheduleBlink();
    });
  }

  void _play(MascotMood mood) {
    _action.stop();
    _shown = mood;
    if (_still) {
      _action.value = _isOneShot(mood) ? 0.5 : 0;     // a frozen, readable pose
      return;
    }
    switch (mood) {
      case MascotMood.thinking:
      case MascotMood.sleep:
        _action.duration = const Duration(milliseconds: 1800);
        _action.repeat();                                // dots / "z" loop
      case MascotMood.wave:
        _runOnce(const Duration(milliseconds: 1200));
      case MascotMood.happy:
      case MascotMood.sad:
        _runOnce(AppMotion.mascot);
      case MascotMood.celebrate:
        _runOnce(AppMotion.celebrate);
      default:
        _action.value = 0;
    }
  }

  void _runOnce(Duration duration) {
    _action.duration = duration;
    _action.forward(from: 0).whenComplete(() {
      if (mounted && _isOneShot(_shown)) setState(() => _shown = MascotMood.idle);
    });
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(                 // decorative: screen readers skip it
      child: RepaintBoundary(                // repaint only the mascot, not the whole screen
        child: SizedBox.square(
          dimension: widget.size,
          child: AnimatedBuilder(
            animation: Listenable.merge([_breath, _blink, _action]),
            builder: (context, child) => CustomPaint(
              painter: _MascotPainter(
                mood: _shown,
                breathe: Curves.easeInOut.transform(_breath.value),
                blink: _blink.value,
                action: _action.value,
                lookX: widget.lookX.clamp(-1.0, 1.0),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Draws the mascot with simple shapes. All sizes are fractions of the widget size `s`,
/// so the same drawing works at 64 px or 200 px.
class _MascotPainter extends CustomPainter {
  _MascotPainter({
    required this.mood,
    required this.breathe,
    required this.blink,
    required this.action,
    required this.lookX,
  });

  final MascotMood mood;
  final double breathe;   // 0..1  (body scale 1.00 → 1.03)
  final double blink;     // 0 open … 1 closed
  final double action;    // 0..1  progress of the mood's animation
  final double lookX;     // -1..1

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final stroke = Paint()
      ..color = AppColors.ink
      ..strokeWidth = s * 0.028
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final ink = Paint()..color = AppColors.ink;

    // Whole-body movement: hop, jump, shrink, breathe
    var dy = 0.0;
    if (mood == MascotMood.happy) dy = -math.sin(action * math.pi) * s * 0.08;
    if (mood == MascotMood.celebrate) dy = -math.sin(action * math.pi) * s * 0.12;
    var scale = 1 + 0.03 * breathe;
    if (mood == MascotMood.sad) scale *= 0.94;

    canvas.save();
    canvas.translate(s / 2, s * 0.52 + dy);   // (0,0) = centre of the body from here on
    canvas.scale(scale);

    final w = s * 0.6;                         // body width
    final h = s * 0.54;                        // body height

    if (mood == MascotMood.celebrate) _confetti(canvas, s);

    // Legs and feet
    for (final side in const [-1.0, 1.0]) {
      canvas.drawLine(Offset(side * w * 0.18, h * 0.4), Offset(side * w * 0.2, h * 0.62), stroke);
      canvas.drawOval(
        Rect.fromCenter(center: Offset(side * w * 0.25, h * 0.64), width: s * 0.09, height: s * 0.045),
        ink,
      );
    }

    // Body: aqua rounded blob (soft water drop) with a small shine
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: w, height: h), Radius.circular(w * 0.42)),
      Paint()..color = AppColors.mid,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(-w * 0.22, -h * 0.3), width: w * 0.16, height: h * 0.09),
      Paint()..color = AppColors.surface.withValues(alpha: 0.35),
    );

    // Eyes and rosy cheeks
    final eyeY = -h * 0.08;
    final eyeR = s * 0.075;
    for (final side in const [-1.0, 1.0]) {
      _eye(canvas, Offset(side * w * 0.19, eyeY), eyeR, stroke);
      canvas.drawCircle(Offset(side * w * 0.33, eyeY + eyeR * 1.35), s * 0.035,
          Paint()..color = AppColors.blush.withValues(alpha: 0.67));
    }

    _mouth(canvas, Offset(0, h * 0.17), s, stroke, ink);
    _arms(canvas, w, h, s, eyeY, eyeR, stroke, ink);
    if (mood == MascotMood.thinking) _thinkingDots(canvas, w, h, s);
    if (mood == MascotMood.sleep) _sleepZ(canvas, w, h, s);

    canvas.restore();
  }

  void _eye(Canvas canvas, Offset c, double r, Paint stroke) {
    final closed = mood == MascotMood.sleep ? 1.0 : blink;
    if (closed > 0.85) {
      // Closed eye: a little curved line
      canvas.drawArc(Rect.fromCircle(center: c, radius: r * 0.7), 0.15, math.pi - 0.3, false, stroke);
      return;
    }
    canvas.drawOval(Rect.fromCenter(center: c, width: r * 2, height: r * 2 * (1 - closed)),
        Paint()..color = AppColors.surface);
    if (closed < 0.5) {
      var px = lookX;
      var py = 0.0;
      if (mood == MascotMood.thinking) {
        px = 0.5;
        py = -0.6;                               // looking up
      }
      if (mood == MascotMood.sad) py = 0.5;      // looking down
      final pupil = c + Offset(px * r * 0.45, py * r * 0.45);
      canvas.drawCircle(pupil, r * 0.5, Paint()..color = AppColors.ink);
      canvas.drawCircle(pupil + Offset(-r * 0.15, -r * 0.18), r * 0.14, Paint()..color = AppColors.surface);
    }
    if (mood == MascotMood.sad) {
      // Droopy eyelid
      canvas.drawRect(Rect.fromLTRB(c.dx - r * 1.2, c.dy - r * 1.3, c.dx + r * 1.2, c.dy - r * 0.35),
          Paint()..color = AppColors.mid);
    }
  }

  void _mouth(Canvas canvas, Offset c, double s, Paint stroke, Paint ink) {
    switch (mood) {
      case MascotMood.happy || MascotMood.celebrate || MascotMood.wave:
        // Big open smile with a tongue
        canvas.drawArc(Rect.fromCenter(center: c, width: s * 0.16, height: s * 0.12), 0, math.pi, true, ink);
        canvas.drawArc(Rect.fromCenter(center: c + Offset(0, s * 0.035), width: s * 0.07, height: s * 0.04),
            0, math.pi, true, Paint()..color = AppColors.blush);
      case MascotMood.sad:
        canvas.drawArc(Rect.fromCenter(center: c + Offset(0, s * 0.04), width: s * 0.12, height: s * 0.07),
            math.pi + 0.3, math.pi - 0.6, false, stroke);                     // frown
      case MascotMood.thinking:
        canvas.drawLine(c + Offset(-s * 0.03, 0), c + Offset(s * 0.04, -s * 0.01), stroke);
      case MascotMood.sleep:
        canvas.drawCircle(c, s * 0.022, stroke);                              // little "o"
      default:
        canvas.drawArc(Rect.fromCenter(center: c - Offset(0, s * 0.02), width: s * 0.12, height: s * 0.07),
            0.3, math.pi - 0.6, false, stroke);                               // small smile
    }
  }

  void _arms(Canvas canvas, double w, double h, double s, double eyeY, double eyeR, Paint stroke, Paint ink) {
    final length = s * 0.17;
    for (final side in const [-1.0, 1.0]) {
      final shoulder = Offset(side * w * 0.46, h * 0.06);
      var handSize = s * 0.032;
      var handPaint = ink;

      // Arm angle measured from "straight down"; bigger = more raised.
      Offset? tip;
      var angle = 0.5;
      switch (mood) {
        case MascotMood.wave when side == 1:
          angle = math.pi - 0.6 + math.sin(action * 4 * math.pi) * 0.4;      // two waves
        case MascotMood.celebrate:
          angle = math.pi - 0.4 + math.sin(action * 6 * math.pi) * 0.15;     // both arms up
        case MascotMood.coverEyes:
          tip = Offset(side * w * 0.19, eyeY);                               // hands over eyes
          handSize = eyeR * 1.05;
          handPaint = Paint()..color = AppColors.primary;
        case MascotMood.thinking when side == 1:
          tip = Offset(w * 0.12, h * 0.3);                                   // hand on chin
        default:
          break;
      }
      tip ??= shoulder + Offset(side * math.sin(angle) * length, math.cos(angle) * length);
      canvas.drawLine(shoulder, tip, stroke);
      canvas.drawCircle(tip, handSize, handPaint);
    }
  }

  void _thinkingDots(Canvas canvas, double w, double h, double s) {
    final visible = (action * 4).floor() % 4;                   // 0,1,2,3 dots, looping
    for (var i = 0; i < visible; i++) {
      canvas.drawCircle(Offset(w * 0.55 + i * s * 0.07, -h * 0.62 - i * s * 0.04),
          s * 0.022 + i * s * 0.006, Paint()..color = AppColors.inkMuted);
    }
  }

  void _sleepZ(Canvas canvas, double w, double h, double s) {
    final painter = TextPainter(
      text: TextSpan(
        text: 'z',
        style: TextStyle(color: AppColors.inkMuted, fontSize: s * 0.13, fontWeight: FontWeight.w800),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, Offset(w * 0.45, -h * 0.75 - action * s * 0.08));   // floats up
  }

  void _confetti(Canvas canvas, double s) {
    const colors = [AppColors.tint, AppColors.surface, AppColors.primary, AppColors.mid, AppColors.blush];
    final radius = s * 0.2 + action * s * 0.35;                  // pieces fly outwards…
    for (var i = 0; i < 10; i++) {
      final a = i * 2 * math.pi / 10;
      canvas.drawCircle(
        Offset(math.cos(a) * radius, math.sin(a) * radius - s * 0.1),
        s * 0.02,
        Paint()..color = colors[i % colors.length].withValues(alpha: 1 - action),   // …and fade
      );
    }
  }

  @override
  bool shouldRepaint(_MascotPainter old) =>
      old.mood != mood ||
      old.breathe != breathe ||
      old.blink != blink ||
      old.action != action ||
      old.lookX != lookX;
}