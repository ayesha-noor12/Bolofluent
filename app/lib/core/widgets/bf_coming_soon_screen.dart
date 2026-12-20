import 'package:flutter/material.dart';

import '../theme/app_accents.dart';
import '../theme/app_sizes.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import 'bf_app_bar.dart';
import 'bf_bits.dart';

/// Shown instead of a dead tap: a back button, the feature's icon in its own accent colour,
/// its name, and one line of what it will do. Nothing in the app should do nothing when tapped —
/// this is what it opens until the real feature is built.
class BfComingSoonScreen extends StatelessWidget {
  const BfComingSoonScreen({
    super.key,
    required this.feature,
    required this.description,
    this.icon = Icons.auto_awesome_rounded,
    this.accent = AppAccent.brand,
  });

  final String feature;
  final String description;
  final IconData icon;
  final AppAccent accent;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: bfAppBar(context, title: feature),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            BfIconBubble(icon, size: AppSizes.tile * 1.6, accent: accent),
            const SizedBox(height: AppSpacing.lg),
            Text(feature, style: AppText.h2, textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.sm),
            Text('This feature is coming soon.', style: AppText.label.copyWith(color: accent.text), textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.xs),
            Text(description, style: AppText.body, textAlign: TextAlign.center),
          ]),
        ),
      ),
    );
  }
}
