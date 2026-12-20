import 'package:flutter/material.dart';

import 'app_colors.dart';

/// One meaning-based accent: [color] for icons/chips/progress bars/chart lines, [tint] for the
/// tile behind them, [text] for text on white (every value below is ≥ 4.5∶1, WCAG AA).
/// Lavender (brand) stays for primary buttons, the selected nav item, links and focus rings —
/// it is never swapped in for one of these.
class AppAccent {
  const AppAccent(this.color, this.tint, this.text);

  final Color color;
  final Color tint;
  final Color text;

  static const AppAccent brand = AppAccent(AppColors.primary, AppColors.tintSoft, AppColors.primaryPressed);
  static const AppAccent writing = AppAccent(AppColors.writing, AppColors.writingTint, AppColors.writingText);
  static const AppAccent speaking = AppAccent(AppColors.speaking, AppColors.speakingTint, AppColors.speakingText);
  static const AppAccent pronunciation =
      AppAccent(AppColors.pronunciation, AppColors.pronunciationTint, AppColors.pronunciationText);
  static const AppAccent vocabulary = AppAccent(AppColors.mint, AppColors.mintTint, AppColors.mintText);
  static const AppAccent reward = AppAccent(AppColors.reward, AppColors.rewardTint, AppColors.rewardText);
  static const AppAccent peers = AppAccent(AppColors.peers, AppColors.peersTint, AppColors.peersText);
}
