import 'package:flutter/material.dart';

import '../../../core/motion/bf_entrance.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import 'auth_kit.dart';

/// The big left-aligned title of the auth screens ("Create\nAccount"): 38 px, light-bold,
/// tight lines; it slides in from the left. An optional muted subtitle sits under it.
/// Use [subtitleSpans] when part of the subtitle must be bold (e.g. the email address).
class AuthTitle extends StatelessWidget {
  const AuthTitle({super.key, required this.title, this.subtitle, this.subtitleSpans});

  final String title;
  final String? subtitle;
  final List<TextSpan>? subtitleSpans;

  static final TextStyle titleStyle = AppText.display.copyWith(
    fontSize: 38,
    height: 1.1,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.8,
    color: AuthColors.title,
  );

  /// Bold dark text inside a subtitle.
  static TextSpan bold(String text) =>
      TextSpan(text: text, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink));

  @override
  Widget build(BuildContext context) {
    final hasSubtitle = subtitle != null || subtitleSpans != null;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      BfEntrance(
        dx: -40,
        offset: 0,
        child: Semantics(header: true, child: Text(title, style: titleStyle)),
      ),
      if (hasSubtitle) ...[
        const SizedBox(height: AppSpacing.sm),
        BfEntrance(
          index: 1,
          child: Text.rich(
            TextSpan(children: subtitleSpans ?? [TextSpan(text: subtitle)]),
            style: AppText.bodySm.copyWith(fontSize: 15, height: 1.45),
          ),
        ),
      ],
    ]);
  }
}
