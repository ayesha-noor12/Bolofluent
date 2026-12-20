import 'package:flutter/material.dart';

import '../../../core/navigation/bf_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_shadows.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../data/journey.dart';
import '../learning_models.dart';
import '../screens/grammar_library_screen.dart';
import '../screens/my_words_screen.dart';

/// Floating white pill-card showing lesson-completion progress: where I am, level progress,
/// and round shortcuts to My words and the Grammar library. On the Learn tab it floats just
/// above the bottom nav ([safeTop]=false); pushed on its own, it floats at the top instead.
class JourneyHeader extends StatelessWidget {
  const JourneyHeader({super.key, required this.current, this.showBack = false, this.safeTop = true});

  final CurrentLevel current;
  final bool showBack;
  final bool safeTop;

  @override
  Widget build(BuildContext context) {
    final zone = JourneyZone.values.firstWhere((z) => z.band == current.cefrBand, orElse: () => JourneyZone.a1);
    final progress = current.totalCount == 0 ? 0.0 : current.completedCount / current.totalCount;
    final card = Padding(
        padding: EdgeInsets.fromLTRB(AppSpacing.md, safeTop ? AppSpacing.xs : 0, AppSpacing.md, 0),
        child: Container(
          padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.sm, AppSpacing.sm),
          decoration: BoxDecoration(
            color: AppColors.surface.withValues(alpha: 0.97),
            borderRadius: BorderRadius.circular(AppRadius.lg),
            boxShadow: AppShadows.soft,
          ),
          child: Row(children: [
            if (showBack) ...[const BfBackButton(), const SizedBox(width: AppSpacing.sm)],
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Row(children: [
                  BfLevelBadge(current.cefrBand),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Text(zone.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.h3),
                  ),
                ]),
                const SizedBox(height: AppSpacing.xs),
                BfProgressBar(value: progress,
                    semanticLabel: '${current.completedCount} of ${current.totalCount} lessons done'),
                const SizedBox(height: AppSpacing.xxs),
                Text('Level ${current.levelNumber} · ${current.completedCount}/${current.totalCount} lessons',
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.caption),
              ]),
            ),
            const SizedBox(width: AppSpacing.xs),
            BfRoundIconButton(
              icon: Icons.menu_book_outlined,
              tooltip: 'My words',
              size: 44,
              variant: BfRoundVariant.soft,
              onPressed: () => BfRoutes.push(context, const MyWordsScreen()),
            ),
            const SizedBox(width: AppSpacing.xxs),
            BfRoundIconButton(
              icon: Icons.rule_rounded,
              tooltip: 'Grammar library',
              size: 44,
              variant: BfRoundVariant.soft,
              onPressed: () => BfRoutes.push(context, const GrammarLibraryScreen()),
            ),
          ]),
        ),
      );
    return safeTop ? SafeArea(bottom: false, child: card) : card;
  }
}
