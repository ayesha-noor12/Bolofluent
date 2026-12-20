import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../motion/motion_prefs.dart';
import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../theme/app_radius.dart';
import '../theme/app_shadows.dart';

enum RecordPhase { idle, recording, processing }

/// The big microphone button. Idle = purple circle with a mic; recording = it morphs into a
/// rounded "stop" square with a breathing ring; processing = three dots.
class BfRecordButton extends StatelessWidget {
  const BfRecordButton({super.key, required this.phase, required this.onTap, this.size = 84});

  final RecordPhase phase;
  final VoidCallback? onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final recording = phase == RecordPhase.recording;
    final label = switch (phase) {
      RecordPhase.idle => 'Start recording',
      RecordPhase.recording => 'Stop recording',
      RecordPhase.processing => 'Working',
    };
    return Semantics(
      button: true,
      label: label,
      child: Tooltip(
        message: label,
        child: GestureDetector(
          onTap: phase == RecordPhase.processing ? null : onTap,
          child: SizedBox.square(
            dimension: size * 1.3,
            child: Stack(alignment: Alignment.center, children: [
              if (recording) _Breath(size: size),
              AnimatedContainer(
                duration: AppMotion.base,
                curve: AppMotion.pop,
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color: recording ? AppColors.error : null,
                  gradient: recording ? null : AppColors.primaryGradient,
                  borderRadius: BorderRadius.circular(recording ? AppRadius.lg : size / 2),
                  boxShadow: AppShadows.glow,
                ),
                child: AnimatedSwitcher(
                  duration: AppMotion.fast,
                  child: switch (phase) {
                    RecordPhase.idle => Icon(Icons.mic_none_rounded, key: const ValueKey('mic'), color: AppColors.onPrimary, size: size * 0.44),
                    RecordPhase.recording =>
                      Icon(Icons.stop_rounded, key: const ValueKey('stop'), color: AppColors.onPrimary, size: size * 0.5),
                    RecordPhase.processing => SizedBox.square(
                        key: const ValueKey('busy'),
                        dimension: size * 0.36,
                        child: const CircularProgressIndicator(color: AppColors.onPrimary, strokeWidth: 3),
                      ),
                  },
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _Breath extends StatefulWidget {
  const _Breath({required this.size});

  final double size;

  @override
  State<_Breath> createState() => _BreathState();
}

class _BreathState extends State<_Breath> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: AppMotion.pulse);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (BfMotion.of(context)) {
      if (!_controller.isAnimating) _controller.repeat(reverse: true);
    } else {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => Container(
        width: widget.size * (1.05 + 0.25 * _controller.value),
        height: widget.size * (1.05 + 0.25 * _controller.value),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.error.withValues(alpha: 0.18 * (1 - _controller.value) + 0.06),
        ),
      ),
    );
  }
}

/// Microphone level bars. While [live], the bars drift so it looks like a running recording
/// (demo levels: there is no audio package yet). Colours: lavender idle, purple when live.
class BfWaveform extends StatefulWidget {
  const BfWaveform({super.key, required this.levels, this.live = false, this.height = 56, this.onPrimary = false});

  final List<double> levels;      // 0..1
  final bool live;
  final double height;
  /// Drawn on a purple card: white bars.
  final bool onPrimary;

  @override
  State<BfWaveform> createState() => _BfWaveformState();
}

class _BfWaveformState extends State<BfWaveform> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: AppMotion.wave);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(BfWaveform oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    if (widget.live && BfMotion.of(context)) {
      if (!_controller.isAnimating) _controller.repeat();
    } else {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        height: widget.height,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => CustomPaint(
            size: Size.infinite,
            painter: _WavePainter(
              levels: widget.levels,
              shift: widget.live ? (_controller.value * widget.levels.length).floor() : 0,
              wobble: _controller.value,
              color: widget.live
                  ? (widget.onPrimary ? AppColors.onPrimary : AppColors.primary)
                  : (widget.onPrimary ? AppColors.onPrimaryGlass : AppColors.tint),
            ),
          ),
        ),
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  _WavePainter({required this.levels, required this.shift, required this.wobble, required this.color});

  final List<double> levels;
  final int shift;
  final double wobble;
  final Color color;

  static const double _gap = 3;
  static const double _bar = 4;

  @override
  void paint(Canvas canvas, Size size) {
    if (levels.isEmpty) return;
    final count = (size.width / (_bar + _gap)).floor();
    final paint = Paint()
      ..color = color
      ..strokeCap = StrokeCap.round
      ..strokeWidth = _bar;
    final mid = size.height / 2;
    for (var i = 0; i < count; i++) {
      final base = levels[(i + shift) % levels.length].clamp(0.05, 1.0);
      final h = (base * (0.85 + 0.15 * math.sin(wobble * 2 * math.pi + i))) * size.height / 2;
      final x = i * (_bar + _gap) + _bar / 2;
      canvas.drawLine(Offset(x, mid - h), Offset(x, mid + h), paint);
    }
  }

  @override
  bool shouldRepaint(_WavePainter oldDelegate) =>
      oldDelegate.shift != shift || oldDelegate.wobble != wobble || oldDelegate.color != color;
}

/// mm:ss for recording timers.
String formatClock(Duration d) =>
    '${d.inMinutes.toString().padLeft(2, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';
