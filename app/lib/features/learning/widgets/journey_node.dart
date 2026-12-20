import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_shadows.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../data/journey.dart';

/// One stop on the road. Look depends on kind (level circle, quiz square, checkpoint flag)
/// and status (done tick, current glowing ring, open, locked).
class JourneyNodeView extends StatelessWidget {
  const JourneyNodeView({super.key, required this.node, required this.onTap});

  final JourneyNode node;
  final VoidCallback onTap;

  static const double size = 64;
  static const double currentSize = 76;

  static double sizeOf(JourneyNode node) =>
      node.status == NodeStatus.current || node.status == NodeStatus.open ? currentSize : size;

  String get _statusWord => switch (node.status) {
        NodeStatus.done => 'done',
        NodeStatus.current => 'you are here',
        NodeStatus.open => 'ready',
        NodeStatus.locked => 'locked',
      };

  @override
  Widget build(BuildContext context) {
    final s = sizeOf(node);
    final highlight = node.status == NodeStatus.current || node.status == NodeStatus.open;
    return Semantics(
      button: true,
      label: '${node.title}, $_statusWord',
      excludeSemantics: true,
      child: BfPressable(
        onTap: onTap,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Hero(
            tag: node.heroTag,
            child: highlight ? _Pulse(size: s, child: _face(s)) : _face(s),
          ),
          const SizedBox(height: AppSpacing.xxs),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 120),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.surface.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: Text(node.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AppText.caption.copyWith(
                      color: node.status == NodeStatus.locked ? AppColors.inkMuted : AppColors.ink)),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _face(double s) {
    final (fill, iconColor, border) = switch (node.status) {
      NodeStatus.done => (AppColors.primary, AppColors.onPrimary, AppColors.primary),
      NodeStatus.current => (AppColors.surface, AppColors.primary, AppColors.primary),
      NodeStatus.open => (AppColors.navDark, AppColors.onPrimary, AppColors.tint),
      NodeStatus.locked => (AppColors.tintSoft, AppColors.inkMuted, AppColors.outline),
    };
    final icon = switch ((node.kind, node.status)) {
      (_, NodeStatus.locked) => Icons.lock_outline_rounded,
      (NodeKind.checkpoint, _) => Icons.flag_outlined,
      (NodeKind.quiz, _) => Icons.quiz_outlined,
      (NodeKind.level, NodeStatus.done) => Icons.check_rounded,
      _ => Icons.play_arrow_rounded,
    };
    final shape = node.kind == NodeKind.level ? BoxShape.circle : BoxShape.rectangle;
    return Material(
      type: MaterialType.transparency,
      child: Container(
        width: s,
        height: s,
        decoration: BoxDecoration(
          color: fill,
          shape: shape,
          borderRadius: shape == BoxShape.rectangle ? BorderRadius.circular(AppRadius.lg) : null,
          border: Border.all(color: border, width: node.status == NodeStatus.current ? 4 : 2),
          boxShadow: node.status == NodeStatus.locked ? null : AppShadows.soft,
        ),
        child: node.kind == NodeKind.level && node.status == NodeStatus.current && node.levelNumber != null
            ? Center(child: Text('${node.levelNumber}', style: AppText.h2.copyWith(color: AppColors.primary)))
            : Icon(icon, color: iconColor, size: s * 0.42),
      ),
    );
  }
}

/// Soft glow that breathes around "you are here" (loops; still when motion is off).
class _Pulse extends StatefulWidget {
  const _Pulse({required this.size, required this.child});

  final double size;
  final Widget child;

  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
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
      child: widget.child,
      builder: (context, child) => DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: AppColors.mid.withValues(alpha: 0.25 + 0.25 * _controller.value),
              blurRadius: 18 + 12 * _controller.value,
              spreadRadius: 2 + 4 * _controller.value,
            ),
          ],
        ),
        child: child,
      ),
    );
  }
}
