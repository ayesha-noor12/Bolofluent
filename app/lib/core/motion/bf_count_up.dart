import 'package:flutter/widgets.dart';

import '../theme/app_motion.dart';
import 'motion_prefs.dart';

/// A number that counts up from [from] to [value] (XP, scores, streaks).
/// Uses the given style; give it tabular figures (AppText.stat) so the digits don't jiggle.
class BfCountUp extends StatelessWidget {
  const BfCountUp({
    super.key,
    required this.value,
    this.from = 0,
    this.style,
    this.prefix = '',
    this.suffix = '',
    this.duration = AppMotion.countUp,
    this.textAlign,
  });

  final int value;
  final int from;
  final TextStyle? style;
  final String prefix;
  final String suffix;
  final Duration duration;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final text = '$prefix$value$suffix';
    if (!BfMotion.of(context)) {
      return Text(text, style: style, textAlign: textAlign);
    }
    return Semantics(
      label: text,
      excludeSemantics: true,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: from.toDouble(), end: value.toDouble()),
        duration: duration,
        curve: AppMotion.standard,
        builder: (context, v, _) =>
            Text('$prefix${v.round()}$suffix', style: style, textAlign: textAlign),
      ),
    );
  }
}
