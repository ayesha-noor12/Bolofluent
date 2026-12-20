import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../data/journey.dart';
import '../learning_models.dart';

/// What the learner can do at a stop.
enum NodeAction { openLevel, startQuiz, review }

/// Bottom sheet for a tapped stop: what it is, its state, and ONE main action.
Future<NodeAction?> showNodeSheet(BuildContext context, JourneyNode node, CurrentLevel current) {
  return showBfSheet<NodeAction>(context, builder: (sheetContext) {
    void choose(NodeAction action) => Navigator.of(sheetContext).pop(action);

    final (String headline, String body, String? button, NodeAction? action) = switch ((node.kind, node.status)) {
      (NodeKind.level, NodeStatus.current) => (
          'You are here',
          '${current.completedCount} of ${current.totalCount} lessons done in "${current.levelTitle}".',
          current.completedCount == 0 ? 'Start level' : 'Continue level',
          NodeAction.openLevel,
        ),
      (NodeKind.level, NodeStatus.done) => (
          'Completed',
          'Nice work. Keep these words fresh with a quick smart review.',
          'Review words',
          NodeAction.review,
        ),
      (NodeKind.quiz, NodeStatus.open) => (
          'Level quiz ready',
          'Calm, timed and full screen. Pass with 70% to move on. Leaving the app ends the quiz.',
          'Start quiz',
          NodeAction.startQuiz,
        ),
      (NodeKind.quiz, _) => (
          'Quiz locked',
          'Finish all ${current.totalCount} lessons of this level to unlock the quiz.',
          null,
          null,
        ),
      (NodeKind.checkpoint, NodeStatus.done) => ('Checkpoint passed', 'You proved this band. Onwards!', null, null),
      (NodeKind.checkpoint, _) => (
          'Checkpoint test',
          'Pass every level of ${node.zone.title} to unlock the checkpoint and move up a band.',
          null,
          null,
        ),
      _ => ('Locked', 'Finish the stops before this one to open it.', null, null),
    };

    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        BfLevelBadge(node.zone.band),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Text(node.zone.name.toUpperCase(), style: AppText.overline),
        ),
        if (node.status == NodeStatus.locked) const Icon(Icons.lock_outline_rounded, color: AppColors.inkMuted, size: 20),
      ]),
      const SizedBox(height: AppSpacing.sm),
      Text(node.title, style: AppText.h2),
      const SizedBox(height: AppSpacing.xxs),
      Align(alignment: Alignment.centerLeft, child: BfStatusPill(headline)),
      const SizedBox(height: AppSpacing.sm),
      Text(body, style: AppText.body),
      const SizedBox(height: AppSpacing.xl),
      if (button != null && action != null)
        BfPillButton(label: button, trailingIcon: Icons.arrow_forward_rounded, onPressed: () => choose(action))
      else
        BfPillButton(label: 'Got it', variant: BfPillVariant.outline, onPressed: () => Navigator.of(sheetContext).pop()),
    ]);
  });
}
