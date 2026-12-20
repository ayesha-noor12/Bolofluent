import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../theme/app_motion.dart';

/// Makes anything feel pressable: shrinks to 97 % and fades to 90 % while the finger is down
/// (same feel as BfButton). Adds a light haptic tick and a button role for screen readers.
class BfPressable extends StatefulWidget {
  const BfPressable({
    super.key,
    required this.child,
    required this.onTap,
    this.haptic = true,
    this.semanticLabel,
    this.scale = AppMotion.pressScale,
  });

  final Widget child;
  final VoidCallback? onTap;      // null = not tappable, no press effect
  final bool haptic;
  final String? semanticLabel;
  final double scale;

  @override
  State<BfPressable> createState() => _BfPressableState();
}

class _BfPressableState extends State<BfPressable> {
  bool _down = false;

  void _set(bool down) {
    if (widget.onTap == null || _down == down) return;
    setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return Semantics(
      button: enabled,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _set(true),
        onTapUp: (_) => _set(false),
        onTapCancel: () => _set(false),
        onTap: enabled
            ? () {
                if (widget.haptic) HapticFeedback.selectionClick();
                widget.onTap!();
              }
            : null,
        child: AnimatedScale(
          scale: _down ? widget.scale : 1,
          duration: AppMotion.instant,
          curve: AppMotion.standard,
          child: AnimatedOpacity(
            opacity: _down ? AppMotion.pressOpacity : 1,
            duration: AppMotion.instant,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
