import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_shadows.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';

/// The feedback sheet that rises after "Check": Correct! / Not quite, the right answer and
/// Continue. Green and rose always come with an icon and a word; the mascot jumps for a right
/// answer and shakes for a wrong one.
class FeedbackPanel extends StatelessWidget {
  const FeedbackPanel({
    super.key,
    required this.correct,
    required this.solution,
    required this.onContinue,
    this.note,
  });

  final bool correct;
  final String solution;
  final String? note;              // e.g. "Watch the spelling"
  final VoidCallback onContinue;

  static const _praise = ['Correct!', 'Nice!', 'Well done!', 'Great!'];

  @override
  Widget build(BuildContext context) {
    final fg = correct ? AppColors.success : AppColors.error;
    final title = correct ? _praise[solution.length % _praise.length] : 'Not quite';
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.lg, AppSpacing.screen,
            AppSpacing.lg + MediaQuery.viewPaddingOf(context).bottom),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
          boxShadow: AppShadows.soft,
        ),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            BfImageMascot(mood: correct ? MascotMood.happy : MascotMood.sad, size: 56),
            const SizedBox(width: AppSpacing.sm),
            Icon(correct ? Icons.check_circle_rounded : Icons.cancel_rounded, color: fg, size: 28),
            const SizedBox(width: AppSpacing.xs),
            Expanded(child: Text(title, style: AppText.h2.copyWith(color: fg))),
          ]),
          if (!correct || note != null) ...[
            const SizedBox(height: AppSpacing.sm),
            if (note != null) Text(note!, style: AppText.bodySm.copyWith(color: AppColors.ink)),
            if (!correct && solution.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(top: AppSpacing.xs),
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.errorBg,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Right answer:', style: AppText.labelSm.copyWith(color: AppColors.inkMuted)),
                  const SizedBox(height: AppSpacing.xxs),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 120),
                    child: SingleChildScrollView(
                        child: Text(solution, style: AppText.bodyLg)),
                  ),
                ]),
              ),
          ],
          const SizedBox(height: AppSpacing.lg),
          BfPillButton(
            label: 'Continue',
            variant: correct ? BfPillVariant.primary : BfPillVariant.danger,
            onPressed: onContinue,
          ),
        ]),
      ),
    );
  }
}
