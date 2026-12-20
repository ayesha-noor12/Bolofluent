import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../motion/bf_confetti.dart';
import '../motion/bf_spring_jump.dart';
import '../theme/app_motion.dart';
import '../widgets/bf_assets.dart';
import 'bf_mascot.dart';

/// The mascot every screen shows.
///
/// If `assets/mascot/mascot_<mood>.png` was added to the app, that PNG is drawn and brought to
/// life with code: a gentle float (±6 px, 3 s loop), breathing (scale 1.00–1.03), an optional
/// drop-in bounce with squash, a cross-fade + small pop when the mood changes, a short shake when
/// it is sad (errors) and a jump + confetti when it is happy or celebrating (success).
///
/// Without the PNG it falls back to the painted [BfMascot], so the app always looks complete.
/// "Remove animations" (and `BfMascot.animate = false` in tests) keeps it perfectly still.
class BfImageMascot extends StatefulWidget {
  const BfImageMascot({
    super.key,
    this.mood = MascotMood.idle,
    this.size = 120,
    this.lookX = 0,
    this.dropIn = false,
  });

  final MascotMood mood;
  final double size;
  final double lookX;
  /// Fall in from above with a squash on landing (screens that open with the mascot).
  final bool dropIn;

  /// The PNG for a mood. Moods without their own picture reuse the closest one.
  static String assetFor(MascotMood mood) => 'assets/mascot/mascot_${switch (mood) {
        MascotMood.idle || MascotMood.sleep => 'idle',
        MascotMood.wave => 'wave',
        MascotMood.thinking => 'thinking',
        MascotMood.happy => 'happy',
        MascotMood.sad => 'sad',
        MascotMood.celebrate => 'celebrate',
        MascotMood.coverEyes => 'cover_eyes',
        MascotMood.lookAtField => 'peek',
      }}.png';

  @override
  State<BfImageMascot> createState() => _BfImageMascotState();
}

class _BfImageMascotState extends State<BfImageMascot> with TickerProviderStateMixin {
  late final AnimationController _float;     // float + breathing loop
  late final AnimationController _drop;      // drop-in with squash
  late final AnimationController _react;     // shake (sad) or jump (happy / celebrate)
  int _burst = 0;                            // new confetti each success
  bool _still = true;
  bool _started = false;

  static bool _isSuccess(MascotMood m) => m == MascotMood.happy || m == MascotMood.celebrate;

  @override
  void initState() {
    super.initState();
    _float = AnimationController(vsync: this, duration: const Duration(seconds: 3));
    _drop = AnimationController(vsync: this, duration: AppMotion.jump, value: 1);
    _react = AnimationController(vsync: this, duration: AppMotion.mascot, value: 1);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = !BfMascot.animate || (MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    if (_started && still == _still) return;
    _still = still;
    if (_still) {
      _float.stop();
      _float.value = 0;
      _drop.value = 1;
      _react.value = 1;
    } else {
      _float.repeat(reverse: true);
      if (!_started && widget.dropIn) _drop.forward(from: 0);
      if (!_started) _reactTo(widget.mood);
    }
    _started = true;
  }

  @override
  void didUpdateWidget(BfImageMascot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mood != widget.mood && !_still) _reactTo(widget.mood);
  }

  void _reactTo(MascotMood mood) {
    if (mood == MascotMood.sad || _isSuccess(mood)) {
      _react.duration = mood == MascotMood.sad ? AppMotion.slow : AppMotion.jump;
      _react.forward(from: 0);
      if (_isSuccess(mood)) setState(() => _burst++);
    }
  }

  @override
  void dispose() {
    _float.dispose();
    _drop.dispose();
    _react.dispose();
    super.dispose();
  }

  bool? get _hasPicture => BfAssets.has(BfImageMascot.assetFor(widget.mood));

  Widget _painted() => BfMascot(mood: widget.mood, size: widget.size, lookX: widget.lookX);

  Widget _picture() {
    final path = BfImageMascot.assetFor(widget.mood);
    return Image.asset(
      path,
      key: ValueKey(path),
      width: widget.size,
      height: widget.size,
      fit: BoxFit.contain,
      gaplessPlayback: true,
      // Not known yet whether the file exists: show the painted mascot until it has loaded.
      frameBuilder: (context, child, frame, sync) => (frame == null && !sync) ? _painted() : child,
      errorBuilder: (context, error, stack) => _painted(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final has = _hasPicture;
    if (has == false) return _painted();

    final picture = AnimatedSwitcher(
      duration: AppMotion.base,
      switchInCurve: AppMotion.pop,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(scale: Tween(begin: 0.9, end: 1.0).animate(animation), child: child),
      ),
      child: KeyedSubtree(key: ValueKey(widget.mood), child: _picture()),
    );

    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: widget.size,
        child: Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
          AnimatedBuilder(
            animation: Listenable.merge([_float, _drop, _react]),
            child: picture,
            builder: (context, child) {
              final f = Curves.easeInOut.transform(_float.value);
              var dy = (f * 2 - 1) * 6;                       // float ±6 px
              var sx = 1 + 0.03 * f;                          // breathe 1.00–1.03
              var sy = sx;
              var dx = 0.0;

              // Drop-in: fall from above, then squash on landing.
              if (_drop.value < 1) {
                final t = _drop.value;
                if (t < 0.6) {
                  dy += -widget.size * 0.8 * (1 - Curves.easeIn.transform(t / 0.6));
                } else {
                  final k = math.sin((t - 0.6) / 0.4 * math.pi);
                  sx *= 1 + AppMotion.squash * k;
                  sy *= 1 - AppMotion.squash * k;
                }
              }

              // Reactions.
              if (_react.value < 1) {
                final t = _react.value;
                if (widget.mood == MascotMood.sad) {
                  dx = math.sin(t * math.pi * 6) * 8 * (1 - t);   // short shake
                } else if (_isSuccess(widget.mood)) {
                  final pose = JumpPose.at(t);
                  dy -= pose.lift * widget.size * 0.22;
                  sx *= pose.scaleX;
                  sy *= pose.scaleY;
                }
              }

              return Transform.translate(
                offset: Offset(dx, dy),
                child: Transform(
                  alignment: Alignment.bottomCenter,
                  transform: Matrix4.diagonal3Values(sx, sy, 1),
                  child: child,
                ),
              );
            },
          ),
          if (_burst > 0)
            Positioned(
              left: -widget.size * 0.5,
              right: -widget.size * 0.5,
              top: -widget.size * 0.4,
              height: widget.size * 1.6,
              child: BfConfetti(key: ValueKey(_burst), pieces: 18, seed: _burst),
            ),
        ]),
      ),
    );
  }
}
