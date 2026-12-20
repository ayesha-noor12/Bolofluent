import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../data/pronunciation_models.dart';

Color markColor(SoundMark mark) => switch (mark) {
      SoundMark.good => AppColors.success,
      SoundMark.close => AppColors.warning,
      SoundMark.miss => AppColors.error,
    };

IconData markIcon(SoundMark mark) => switch (mark) {
      SoundMark.good => Icons.check_circle_rounded,
      SoundMark.close => Icons.adjust_rounded,
      SoundMark.miss => Icons.cancel_rounded,
    };

/// The word with each part coloured by its mark; the trained sound is underlined.
/// Colour is never alone: [MarkList] repeats every part with an icon and a word.
class MarkedWord extends StatelessWidget {
  const MarkedWord({super.key, required this.result});

  final WordResult result;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: result.parts.map((p) => '${p.text}: ${p.mark.label}').join(', '),
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text.rich(TextSpan(children: [
          for (final p in result.parts)
            TextSpan(
              text: p.text,
              style: AppText.display.copyWith(
                color: markColor(p.mark),
                decoration: p.focus ? TextDecoration.underline : null,
                decorationColor: markColor(p.mark),
                decorationThickness: 2,
              ),
            ),
        ])),
      ),
    );
  }
}

class MarkList extends StatelessWidget {
  const MarkList({super.key, required this.result});

  final WordResult result;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.xs,
      children: [
        for (final p in result.parts)
          Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(markIcon(p.mark), size: 18, color: markColor(p.mark)),
            const SizedBox(width: AppSpacing.xxs),
            Text('"${p.text}" ${p.mark.label.toLowerCase()}', style: AppText.labelSm.copyWith(color: AppColors.ink)),
          ]),
      ],
    );
  }
}
