import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_shadows.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/exercises.dart';

/// Build the sentence: tap tiles to move them up into the answer line; tap again to send back.
class WordOrderView extends StatefulWidget {
  const WordOrderView({super.key, required this.exercise, required this.onChanged, required this.checked});

  final WordOrderExercise exercise;
  final ValueChanged<Object?> onChanged;
  final bool checked;

  @override
  State<WordOrderView> createState() => _WordOrderViewState();
}

class _WordOrderViewState extends State<WordOrderView> {
  final List<int> _chosen = [];        // tile indexes in answer order

  void _toggle(int i) {
    setState(() => _chosen.contains(i) ? _chosen.remove(i) : _chosen.add(i));
    final tiles = widget.exercise.tiles;
    widget.onChanged(_chosen.length == tiles.length ? [for (final k in _chosen) tiles[k]] : null);
  }

  @override
  Widget build(BuildContext context) {
    final tiles = widget.exercise.tiles;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(
        constraints: const BoxConstraints(minHeight: 120),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.outline, width: 1.5),
          boxShadow: AppShadows.soft,
        ),
        child: Wrap(spacing: AppSpacing.xs, runSpacing: AppSpacing.xs, children: [
          for (final i in _chosen) _Tile(text: tiles[i], onTap: widget.checked ? null : () => _toggle(i)),
        ]),
      ),
      const SizedBox(height: AppSpacing.xl),
      Wrap(spacing: AppSpacing.xs, runSpacing: AppSpacing.xs, alignment: WrapAlignment.center, children: [
        for (var i = 0; i < tiles.length; i++)
          AnimatedOpacity(
            duration: AppMotion.fast,
            opacity: _chosen.contains(i) ? 0.25 : 1,
            child: _Tile(text: tiles[i], onTap: widget.checked || _chosen.contains(i) ? null : () => _toggle(i)),
          ),
      ]),
    ]);
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.text, required this.onTap});

  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return BfPressable(
      onTap: onTap,
      semanticLabel: text,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
        decoration: BoxDecoration(
          color: AppColors.tintSoft,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(color: AppColors.tint, width: 1.5),
        ),
        child: Text(text, style: AppText.label.copyWith(color: AppColors.ink)),
      ),
    );
  }
}
