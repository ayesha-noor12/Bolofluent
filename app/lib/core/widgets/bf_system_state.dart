import 'package:flutter/material.dart';

import '../api_client.dart';
import '../motion/bf_entrance.dart';
import '../theme/app_spacing.dart';
import 'bf_hero_title.dart';
import 'bf_illustration.dart';
import 'bf_pill_button.dart';

/// What kind of problem an error is, so the right full-screen state can be shown.
enum BfProblem { offline, sessionExpired, other }

/// Reads the friendly messages ApiClient produces (no change to ApiClient needed).
BfProblem classifyError(Object? error) {
  if (error is ApiException) {
    final m = error.message.toLowerCase();
    if (m.contains('cannot reach the server') || m.contains('check your internet') || m.contains('check your connection')) {
      return BfProblem.offline;
    }
    if (m.contains('session has ended')) return BfProblem.sessionExpired;
  }
  return BfProblem.other;
}

/// A whole-screen state: illustration, title, message and up to two actions.
/// Used for no internet, session expired, microphone blocked and update required.
class BfSystemState extends StatelessWidget {
  const BfSystemState({
    super.key,
    required this.illo,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.secondaryLabel,
    this.onSecondary,
  });

  final Illo illo;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.screen),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight - AppSpacing.screen * 2),
          child: BfEntrance(
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              BfIllustration(illo, size: 170, glow: true),
              const SizedBox(height: AppSpacing.xl),
              BfHeroTitle(title, center: true, subtitle: message),
              if (actionLabel != null) ...[
                const SizedBox(height: AppSpacing.xl),
                BfPillButton(label: actionLabel!, onPressed: onAction),
              ],
              if (secondaryLabel != null) ...[
                const SizedBox(height: AppSpacing.sm),
                BfPillButton(label: secondaryLabel!, variant: BfPillVariant.ghost, onPressed: onSecondary),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}
