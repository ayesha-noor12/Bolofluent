import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import 'bf_bits.dart';
import 'bf_card.dart';

/// Explainable feedback: what you said → a better way → why.
/// Wrong and right lines always carry an icon and a word, never colour alone.
class BfTipCard extends StatelessWidget {
  const BfTipCard({super.key, required this.said, required this.better, required this.why, this.title, this.icon});

  final String said;
  final String better;
  final String why;
  final String? title;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return BfCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (title != null) ...[
          Row(children: [
            if (icon != null) ...[BfIconBubble(icon!, size: 36), const SizedBox(width: AppSpacing.xs)],
            Expanded(child: Text(title!, style: AppText.label)),
          ]),
          const SizedBox(height: AppSpacing.sm),
        ],
        _Line(icon: Icons.cancel_outlined, color: AppColors.error, label: 'You said', text: said),
        const SizedBox(height: AppSpacing.xs),
        _Line(icon: Icons.check_circle_outline_rounded, color: AppColors.success, label: 'Better', text: better),
        const SizedBox(height: AppSpacing.sm),
        Text(why, style: AppText.bodySm),
      ]),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.icon, required this.color, required this.label, required this.text});

  final IconData icon;
  final Color color;
  final String label;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, size: 18, color: color),
      const SizedBox(width: AppSpacing.xs),
      Expanded(
        child: Text.rich(TextSpan(children: [
          TextSpan(text: '$label: ', style: AppText.labelSm.copyWith(color: color)),
          TextSpan(text: text, style: AppText.body.copyWith(color: AppColors.ink)),
        ])),
      ),
    ]);
  }
}
