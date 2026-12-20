import 'package:flutter/material.dart';

import '../mascot/bf_image_mascot.dart';
import '../mascot/bf_mascot.dart';
import '../motion/motion_prefs.dart';
import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../theme/app_radius.dart';
import '../theme/app_shadows.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import 'bf_audio_button.dart';

/// A chat bubble. Partner (AI or peer): white, left, with a listen button.
/// Learner: purple, right, white text.
class BfChatBubble extends StatelessWidget {
  const BfChatBubble({super.key, required this.text, required this.mine, this.name, this.listen = true, this.leading});

  final String text;
  final bool mine;
  final String? name;
  final bool listen;

  /// Shown left of other people's bubbles; the mascot by default (AI partner).
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    const r = Radius.circular(AppRadius.lg - 4);
    final bubble = Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.sm + 2),
      decoration: BoxDecoration(
        color: mine ? null : AppColors.surface,
        gradient: mine ? AppColors.primaryGradient : null,
        boxShadow: AppShadows.soft,
        borderRadius: BorderRadius.only(
          topLeft: r,
          topRight: r,
          bottomLeft: mine ? r : const Radius.circular(6),
          bottomRight: mine ? const Radius.circular(6) : r,
        ),
      ),
      child: Text(text, style: AppText.bodyLg.copyWith(color: mine ? AppColors.onPrimary : AppColors.ink)),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        mainAxisAlignment: mine ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!mine) ...[leading ?? const BfImageMascot(size: 36), const SizedBox(width: AppSpacing.xs)],
          Flexible(
            child: Column(
              crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                if (name != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xxs, left: 4, right: 4),
                    child: Text(name!, style: AppText.caption),
                  ),
                bubble,
              ],
            ),
          ),
          if (!mine && listen) ...[const SizedBox(width: AppSpacing.xxs), BfAudioButton(text: text, size: 36)],
          if (mine) const SizedBox(width: AppSpacing.lg),
        ],
      ),
    );
  }
}

/// Three dots that rise in turn: "the other side is typing".
class BfTypingDots extends StatefulWidget {
  const BfTypingDots({super.key, this.leading});

  final Widget? leading;

  @override
  State<BfTypingDots> createState() => _BfTypingDotsState();
}

class _BfTypingDotsState extends State<BfTypingDots> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: AppMotion.celebrate);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (BfMotion.of(context)) {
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
    return Semantics(
      label: 'Typing',
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        widget.leading ?? const BfImageMascot(size: 36, mood: MascotMood.thinking),
        const SizedBox(width: AppSpacing.xs),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            boxShadow: AppShadows.soft,
          ),
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) => Row(mainAxisSize: MainAxisSize.min, children: [
              for (var i = 0; i < 3; i++)
                Transform.translate(
                  offset: Offset(0, -3 * (1 - ((_controller.value * 3 - i).abs()).clamp(0.0, 1.0))),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(color: AppColors.mid, shape: BoxShape.circle),
                  ),
                ),
            ]),
          ),
        ),
      ]),
    );
  }
}
