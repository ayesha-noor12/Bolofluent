import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../data/placement_models.dart';

/// Shown before each part of the test: "Part 2 of 4 · Grammar".
class SectionIntro extends StatelessWidget {
  const SectionIntro({
    super.key,
    required this.section,
    required this.itemCount,
  });

  final PlacementSection section;
  final int itemCount;

  @override
  Widget build(BuildContext context) {
    final part = section.index + 1;
    final total = PlacementSection.values.length;
    final items = itemCount == 1 ? '1 task' : '$itemCount questions';

    return Column(mainAxisSize: MainAxisSize.min, children: [
      BfIconBubble(section.skill.icon, size: 88),
      const SizedBox(height: AppSpacing.xl),
      Text('PART $part OF $total', style: AppText.overline),
      const SizedBox(height: AppSpacing.sm),
      BfHeroTitle(section.label, center: true, subtitle: section.instruction),
      const SizedBox(height: AppSpacing.md),
      BfStatusPill(items),
    ]);
  }
}
