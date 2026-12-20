import 'dart:async';

import 'package:flutter/material.dart';

import '../speaker.dart';
import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../theme/app_shadows.dart';
import '../theme/app_text.dart';
import '../motion/bf_pressable.dart';

/// Round "listen" button: reads [text] aloud with the phone's text-to-speech (Speaker).
/// While speaking it shows a filled icon for a moment.
class BfAudioButton extends StatefulWidget {
  const BfAudioButton({
    super.key,
    required this.text,
    this.size = 44,
    this.filled = false,
    this.slow = false,
  });

  final String text;
  final double size;
  final bool filled;       // purple fill (big listen button in exercises)
  final bool slow;         // turtle icon: listen slowly

  /// Tests replace this so no platform channel is called.
  static Future<void> Function(String text) speak = _speakWithTts;

  static Future<void> _speakWithTts(String text) => Speaker.instance.speak(text);

  /// How long the "playing" look stays (TTS gives no reliable end signal on every phone).
  static const Duration playingLook = Duration(milliseconds: 1200);

  @override
  State<BfAudioButton> createState() => _BfAudioButtonState();
}

class _BfAudioButtonState extends State<BfAudioButton> {
  bool _playing = false;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _play() async {
    setState(() => _playing = true);
    _timer?.cancel();
    _timer = Timer(BfAudioButton.playingLook, () {
      if (mounted) setState(() => _playing = false);
    });
    try {
      await BfAudioButton.speak(widget.text);
    } catch (_) {
      // No TTS engine on this phone: the button simply does nothing.
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.slow) return _slowChip(context);
    final fill = widget.filled
        ? (_playing ? AppColors.primaryPressed : AppColors.primary)
        : (_playing ? AppColors.tint : AppColors.tintSoft);
    final iconColor = widget.filled ? AppColors.onPrimary : AppColors.ink;
    final icon = _playing ? Icons.volume_up_rounded : Icons.volume_up_outlined;
    return Tooltip(
      message: 'Listen',
      child: BfPressable(
        onTap: _play,
        semanticLabel: 'Listen',
        child: AnimatedContainer(
          duration: AppMotion.fast,
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            color: fill,
            shape: BoxShape.circle,
            boxShadow: widget.filled ? AppShadows.soft : null,
          ),
          child: Icon(icon, color: iconColor, size: widget.size * 0.5),
        ),
      ),
    );
  }

  /// The slow-speed (0.5×) variant: a small, clearly-labelled chip next to the big listen
  /// button, not another plain round button (Material has no turtle icon; this is the
  /// closest built-in "slow" glyph).
  Widget _slowChip(BuildContext context) {
    final fill = _playing ? AppColors.tint : AppColors.tintSoft;
    return Tooltip(
      message: 'Listen slowly',
      child: BfPressable(
        onTap: _play,
        semanticLabel: 'Listen slowly',
        child: AnimatedContainer(
          duration: AppMotion.fast,
          height: widget.size,
          padding: EdgeInsets.symmetric(horizontal: widget.size * 0.22),
          decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(widget.size / 2)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.slow_motion_video_rounded, color: AppColors.ink, size: widget.size * 0.46),
            const SizedBox(width: 4),
            Text('Slow', style: AppText.labelSm.copyWith(color: AppColors.ink)),
          ]),
        ),
      ),
    );
  }
}
