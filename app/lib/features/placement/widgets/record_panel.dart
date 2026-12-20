import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_shadows.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';

enum RecordState { idle, recording, done }

/// Big record button + waveform (UI_SPEC §7: no audio packages yet — the waveform is driven by
/// the repository's demo levels). Tap: idle → recording → done; tap "done" to record again.
class RecordPanel extends StatelessWidget {
  const RecordPanel({
    super.key,
    required this.state,
    required this.waveform,
    required this.onTap,
  });

  final RecordState state;
  final List<double> waveform;
  final VoidCallback onTap;

  static const double _buttonSize = 88;
  static const double _iconSize = 40;

  @override
  Widget build(BuildContext context) {
    final (icon, fill, label) = switch (state) {
      RecordState.idle => (Icons.mic_none_rounded, AppColors.primary, 'Tap to record'),
      RecordState.recording => (Icons.stop_rounded, AppColors.error, 'Recording… tap to stop'),
      RecordState.done => (Icons.check_rounded, AppColors.success, 'Done — tap to record again'),
    };

    return Column(mainAxisSize: MainAxisSize.min, children: [
      _Waveform(levels: waveform, active: state == RecordState.recording),
      const SizedBox(height: AppSpacing.lg),
      Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: AppMotion.base,
            curve: AppMotion.standard,
            width: _buttonSize,
            height: _buttonSize,
            decoration: BoxDecoration(shape: BoxShape.circle, color: fill, boxShadow: AppShadows.glow),
            child: Icon(icon, size: _iconSize, color: AppColors.onPrimary),
          ),
        ),
      ),
      const SizedBox(height: AppSpacing.sm),
      Text(label, style: AppText.label.copyWith(color: AppColors.inkMuted)),
    ]);
  }
}

/// Bars that move through the demo levels while recording; flat and quiet otherwise.
class _Waveform extends StatefulWidget {
  const _Waveform({required this.levels, required this.active});

  final List<double> levels;
  final bool active;

  static const int _bars = 24;
  static const double _barWidth = 4;
  static const double _minHeight = 6;
  static const double _maxHeight = 48;

  @override
  State<_Waveform> createState() => _WaveformState();
}

class _WaveformState extends State<_Waveform> with SingleTickerProviderStateMixin {
  late final AnimationController _loop;

  @override
  void initState() {
    super.initState();
    _loop = AnimationController(vsync: this, duration: AppMotion.celebrate * 2);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(_Waveform oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  /// Loop only while recording, and never when the phone asks for no animations.
  void _sync() {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (widget.active && !still) {
      if (!_loop.isAnimating) _loop.repeat();
    } else {
      _loop.stop();
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final levels = widget.levels.isEmpty ? const [0.0] : widget.levels;
    return SizedBox(
      height: _Waveform._maxHeight,
      child: AnimatedBuilder(
        animation: _loop,
        builder: (context, _) {
          final shift = (_loop.value * levels.length).floor();
          return Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(_Waveform._bars, (i) {
              final level = widget.active ? levels[(i + shift) % levels.length] : 0.0;
              return AnimatedContainer(
                duration: AppMotion.fast,
                margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs / 2),
                width: _Waveform._barWidth,
                height: _Waveform._minHeight +
                    level * (_Waveform._maxHeight - _Waveform._minHeight),
                decoration: BoxDecoration(
                  color: widget.active ? AppColors.primary : AppColors.tint,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              );
            }),
          );
        },
      ),
    );
  }
}
