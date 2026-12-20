import 'dart:async';

import 'package:flutter/widgets.dart';

import '../theme/app_motion.dart';
import 'motion_prefs.dart';

/// Fade + 16 px rise when a widget first appears (UI_SPEC §2.6 list/card entrance).
/// Give list items `index` to stagger them by [stagger] (50 ms) each.
/// Optional: slide in sideways ([dx]) or pop from a smaller size ([scaleFrom], with [curve]).
class BfEntrance extends StatefulWidget {
  const BfEntrance({
    super.key,
    required this.child,
    this.index = 0,
    this.delay = Duration.zero,
    this.offset = AppMotion.itemSlide,
    this.duration = AppMotion.slow,
    this.dx = 0,
    this.scaleFrom = 1,
    this.curve = AppMotion.standard,
    this.stagger = AppMotion.stagger,
  });

  final Widget child;
  final int index;
  final Duration delay;
  final double offset;       // how far it rises (px)
  final Duration duration;
  final double dx;           // how far it slides in from the side (negative = from the left)
  final double scaleFrom;
  final Curve curve;
  final Duration stagger;

  /// Stagger stops growing after this many items, so long lists don't wait forever.
  static const int maxStagger = 8;

  @override
  State<BfEntrance> createState() => _BfEntranceState();
}

class _BfEntranceState extends State<BfEntrance> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _timer;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!BfMotion.of(context)) {
      _controller.value = 1;
      return;
    }
    final wait = widget.delay +
        widget.stagger * widget.index.clamp(0, BfEntrance.maxStagger);
    if (wait == Duration.zero) {
      _controller.forward();
    } else {
      _timer = Timer(wait, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final v = widget.curve.transform(_controller.value);     // may overshoot 1 (a pop)
        final moved = Transform.translate(
          offset: Offset((1 - v) * widget.dx, (1 - v) * widget.offset),
          child: widget.scaleFrom == 1
              ? child
              : Transform.scale(scale: widget.scaleFrom + (1 - widget.scaleFrom) * v, child: child),
        );
        return Opacity(opacity: AppMotion.standard.transform(_controller.value), child: moved);
      },
    );
  }
}
