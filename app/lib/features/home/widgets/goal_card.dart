import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import 'water_ring.dart';

/// Daily goal and streak calendar (shown on Progress): the water ring, what is left today,
/// and the week as 7 round drops.
class GoalCard extends StatelessWidget {
  const GoalCard({super.key, required this.minutesToday, required this.goalMinutes, required this.week, this.today});

  final int minutesToday;
  final int goalMinutes;
  final List<bool> week;          // Mon..Sun
  final DateTime? today;

  static const _days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final met = goalMinutes > 0 && minutesToday >= goalMinutes;
    final extra = minutesToday - goalMinutes;
    final weekday = (today ?? DateTime.now()).weekday;
    return BfCard(
      child: Column(children: [
        Row(children: [
          WaterRing(
            // The ring itself fills to 100 % max; the number still shows the true total.
            value: goalMinutes == 0 ? 0 : (minutesToday / goalMinutes).clamp(0, 1),
            label: '${minutesToday.clamp(0, 999)}/$goalMinutes',
            caption: 'min today',
            size: 112,
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('DAILY GOAL', style: AppText.overline),
              const SizedBox(height: AppSpacing.xxs),
              Text('$minutesToday min today · goal $goalMinutes min', style: AppText.h3),
              const SizedBox(height: AppSpacing.xxs),
              if (met) ...[
                Row(children: [
                  const Icon(Icons.check_circle_rounded, size: 16, color: AppColors.success),
                  const SizedBox(width: AppSpacing.xxs),
                  Text('Goal met ✓', style: AppText.bodySm.copyWith(color: AppColors.success, fontWeight: FontWeight.w700)),
                ]),
                if (extra > 0)
                  Text('+$extra min extra', style: AppText.bodySm.copyWith(color: AppColors.success)),
              ] else
                Text('A little practice keeps your streak going.', style: AppText.bodySm),
            ]),
          ),
        ]),
        const SizedBox(height: AppSpacing.lg),
        Semantics(
          label: 'This week: ${week.where((d) => d).length} of 7 days reached',
          excludeSemantics: true,
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            for (var i = 0; i < 7; i++)
              Flexible(
                child: _Day(
                  letter: _days[i],
                  reached: i < week.length && week[i],
                  isToday: i + 1 == weekday,
                  todayDone: met,
                ),
              ),
          ]),
        ),
      ]),
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({required this.letter, required this.reached, required this.isToday, required this.todayDone});

  final String letter;
  final bool reached;
  final bool isToday;
  final bool todayDone;

  static const double _size = 34;

  @override
  Widget build(BuildContext context) {
    final filled = reached || (isToday && todayDone);
    return Column(children: [
      AnimatedContainer(
        duration: AppMotion.base,
        width: _size,
        height: _size,
        decoration: BoxDecoration(
          color: filled ? AppColors.primary : AppColors.tintSoft,
          shape: BoxShape.circle,
          border: isToday ? Border.all(color: AppColors.navDark, width: 2) : null,
        ),
        child: Icon(filled ? Icons.check_rounded : Icons.water_drop_outlined,
            size: 16, color: filled ? AppColors.onPrimary : AppColors.mid),
      ),
      const SizedBox(height: AppSpacing.xxs),
      Text(letter,
          style: AppText.caption.copyWith(
              color: isToday ? AppColors.ink : AppColors.inkMuted,
              fontWeight: isToday ? FontWeight.w800 : FontWeight.w500)),
    ]);
  }
}
