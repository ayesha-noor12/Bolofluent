import 'package:flutter/material.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/widgets/widgets.dart';
import '../../writing/writing_models.dart';

/// The learner's last writing (REAL data) or a calm invitation when there is none.
/// Shown on Progress.
class RecentWritingCard extends StatelessWidget {
  const RecentWritingCard({super.key, required this.item, required this.loaded, required this.onOpen});

  final SubmissionSummary? item;
  final bool loaded;            // false while loading
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    if (!loaded) {
      return const BfShimmer(child: BfSkeletonBox(height: 88, radius: AppRadius.lg));
    }
    final item = this.item;
    return BfCard(
      padding: const EdgeInsets.all(8),
      child: BfListTile(
        icon: Icons.edit_note_rounded,
        title: item == null ? 'No writing yet' : item.topic,
        subtitle: item == null
            ? 'Write a few sentences and get instant feedback.'
            : 'Score ${item.score} · ${item.errorCount} errors · ${item.warningCount} warnings',
        trailing: item == null ? null : BfLevelBadge(item.estimatedLevel),
        onTap: onOpen,
      ),
    );
  }
}
