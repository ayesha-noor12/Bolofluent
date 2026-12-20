import 'package:flutter/material.dart';

import '../motion/bf_pressable.dart';
import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';

/// The state of one answer option. After "Check" an option shows whether it was right:
/// always with an icon and a word for screen readers, never colour alone.
enum BfOptionState { idle, selected, correct, wrong }

/// One MCQ answer: a large 64 px pill. White with a thin lavender border; selected = solid
/// lavender; correct = green with a tick; wrong = rose with a cross.
/// Put four in a 2 × 2 grid with [BfOptionGrid].
class BfOptionPill extends StatelessWidget {
  const BfOptionPill({
    super.key,
    required this.label,
    required this.state,
    required this.onTap,
    this.leading,
    this.alignStart = false,
  });

  final String label;
  final BfOptionState state;
  final VoidCallback? onTap;
  final Widget? leading;
  /// Long answers (sentences in a list) read better left-aligned.
  final bool alignStart;

  static const double height = 64;

  @override
  Widget build(BuildContext context) {
    final (Color fill, Color border, IconData? icon, Color fg) = switch (state) {
      BfOptionState.correct => (AppColors.successBg, AppColors.success, Icons.check_circle_outline_rounded, AppColors.success),
      BfOptionState.wrong => (AppColors.errorBg, AppColors.error, Icons.cancel_outlined, AppColors.error),
      BfOptionState.selected => (AppColors.tint, AppColors.tint, null, AppColors.ink),
      BfOptionState.idle => (AppColors.surface, AppColors.outline, null, AppColors.ink),
    };
    return Semantics(
      selected: state == BfOptionState.selected,
      button: true,
      label: switch (state) {
        BfOptionState.correct => '$label, correct',
        BfOptionState.wrong => '$label, wrong',
        _ => label,
      },
      excludeSemantics: true,
      child: BfPressable(
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppMotion.fast,
          curve: AppMotion.standard,
          constraints: const BoxConstraints(minHeight: height),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(color: border, width: state == BfOptionState.idle ? 1.5 : 2),
          ),
          child: Row(
            mainAxisAlignment: alignStart ? MainAxisAlignment.start : MainAxisAlignment.center,
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: AppSpacing.sm)],
              Flexible(
                child: Text(
                  label,
                  textAlign: alignStart ? TextAlign.start : TextAlign.center,
                  style: AppText.label,
                ),
              ),
              if (icon != null) ...[const SizedBox(width: AppSpacing.xs), Icon(icon, color: fg, size: 22)],
            ],
          ),
        ),
      ),
    );
  }
}

/// Options in a 2 × 2 grid of equal pills (falls back to one column for long answers or
/// on very narrow screens / large text, so nothing ever overflows).
class BfOptionGrid extends StatelessWidget {
  const BfOptionGrid({super.key, required this.children, this.forceColumn = false});

  final List<Widget> children;
  final bool forceColumn;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final scale = MediaQuery.textScalerOf(context).scale(10) / 10;
      final column = forceColumn || box.maxWidth < 300 || (box.maxWidth < 340 && scale > 1.25);
      if (column) {
        return Column(children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.sm),
            SizedBox(width: double.infinity, child: children[i]),
          ],
        ]);
      }
      final rows = <Widget>[];
      for (var i = 0; i < children.length; i += 2) {
        if (i > 0) rows.add(const SizedBox(height: AppSpacing.sm));
        rows.add(IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(child: children[i]),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: i + 1 < children.length ? children[i + 1] : const SizedBox.shrink()),
          ]),
        ));
      }
      return Column(children: rows);
    });
  }
}
