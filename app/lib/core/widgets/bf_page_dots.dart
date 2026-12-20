import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';

/// Page indicator: the active dot stretches into a short purple pill.
class BfPageDots extends StatelessWidget {
  const BfPageDots({super.key, required this.count, required this.active});

  final int count;
  final int active;

  static const double _dot = 8;
  static const double _activeWidth = 24;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Page ${active + 1} of $count',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < count; i++)
            AnimatedContainer(
              duration: AppMotion.base,
              curve: AppMotion.standard,
              margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs),
              width: i == active ? _activeWidth : _dot,
              height: _dot,
              decoration: BoxDecoration(
                color: i == active ? AppColors.primary : AppColors.tint,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
            ),
        ],
      ),
    );
  }
}
