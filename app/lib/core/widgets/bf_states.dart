import 'package:flutter/material.dart';

import '../mascot/bf_image_mascot.dart';
import '../mascot/bf_mascot.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import 'bf_pill_button.dart';

/// Shown while data loads: purple spinner + optional text.
class BfLoading extends StatelessWidget {
  const BfLoading({super.key, this.message});
  final String? message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const CircularProgressIndicator(color: AppColors.primary, backgroundColor: AppColors.tintSoft),
        if (message != null) ...[
          const SizedBox(height: AppSpacing.md),
          Text(message!, textAlign: TextAlign.center, style: AppText.bodySm),
        ],
      ]),
    );
  }
}

/// AI is working (checking writing, scoring speech): thinking mascot + message.
class BfLoadingMascot extends StatelessWidget {
  const BfLoadingMascot({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const BfImageMascot(mood: MascotMood.thinking, size: 130),
          const SizedBox(height: AppSpacing.xl),
          Text(message, textAlign: TextAlign.center, style: AppText.h3),
        ]),
      ),
    );
  }
}

/// Nothing to show yet: mascot (default asleep) + title + message + optional action.
class BfEmptyState extends StatelessWidget {
  const BfEmptyState({
    super.key,
    required this.title,
    required this.message,
    this.mood = MascotMood.sleep,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String message;
  final MascotMood mood;
  final String? actionLabel;
  final VoidCallback? onAction;

  static const double _mascotSize = 140;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          BfImageMascot(mood: mood, size: _mascotSize),
          const SizedBox(height: AppSpacing.xl),
          Text(title, style: AppText.h2, textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.xs),
          Text(message, style: AppText.body, textAlign: TextAlign.center),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: AppSpacing.xl),
            BfPillButton(label: actionLabel!, onPressed: onAction, expand: false),
          ],
        ]),
      ),
    );
  }
}

/// Something failed: sad mascot (it shakes once) + friendly message + Try again.
class BfErrorState extends StatelessWidget {
  const BfErrorState({super.key, required this.message, this.onRetry});
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return BfEmptyState(
      mood: MascotMood.sad,
      title: 'Something went wrong',
      message: message,
      actionLabel: onRetry == null ? null : 'Try again',
      onAction: onRetry,
    );
  }
}
