import 'package:flutter/material.dart';

import '../motion/bf_pressable.dart';
import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';

/// Plain text tabs (Day · Week · Month · Year): the active one dark and bold.
class BfTextTabs extends StatelessWidget {
  const BfTextTabs({super.key, required this.labels, required this.selected, required this.onChanged});

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(spacing: AppSpacing.lg, runSpacing: AppSpacing.xs, children: [
      for (var i = 0; i < labels.length; i++)
        Semantics(
          button: true,
          selected: i == selected,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onChanged(i),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: AnimatedDefaultTextStyle(
                duration: AppMotion.fast,
                style: i == selected
                    ? AppText.label.copyWith(color: AppColors.ink, fontWeight: FontWeight.w800)
                    : AppText.label.copyWith(color: AppColors.inkMuted, fontWeight: FontWeight.w500),
                child: Text(labels[i]),
              ),
            ),
          ),
        ),
    ]);
  }
}

/// One stop on the roadmap.
class BfTimelineItem {
  const BfTimelineItem({
    required this.title,
    required this.icon,
    this.subtitle,
    this.done = false,
    this.current = false,
    this.onTap,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final IconData icon;
  final bool done;
  final bool current;
  final VoidCallback? onTap;
  final Widget? trailing;
}

/// Roadmap / timeline: rounded pale-lavender pills with a small icon circle, joined by a thin
/// vertical line; a dark marker shows where the learner is now.
class BfTimeline extends StatelessWidget {
  const BfTimeline({super.key, required this.items});

  final List<BfTimelineItem> items;

  static const double _rail = 28;

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      for (var i = 0; i < items.length; i++)
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SizedBox(
              width: _rail,
              child: CustomPaint(
                painter: _RailPainter(
                  first: i == 0,
                  last: i == items.length - 1,
                  current: items[i].current,
                  done: items[i].done,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: i == items.length - 1 ? 0 : AppSpacing.sm),
                child: _Stop(item: items[i]),
              ),
            ),
          ]),
        ),
    ]);
  }
}

class _Stop extends StatelessWidget {
  const _Stop({required this.item});

  final BfTimelineItem item;

  @override
  Widget build(BuildContext context) {
    final fill = item.current ? AppColors.surface : (item.done ? AppColors.tintSoft : const Color(0xFFF4F0FF));
    return Semantics(
      label: '${item.title}${item.done ? ', done' : ''}${item.current ? ', now' : ''}',
      button: item.onTap != null,
      excludeSemantics: true,
      child: BfPressable(
        onTap: item.onTap,
        haptic: false,
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.fromLTRB(AppSpacing.xs, AppSpacing.xs, AppSpacing.md, AppSpacing.xs),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: item.current ? Border.all(color: AppColors.tint, width: 1.5) : null,
            boxShadow: item.current ? const [BoxShadow(color: AppColors.shadow, blurRadius: 24, offset: Offset(0, 8))] : null,
          ),
          child: Row(children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: item.done ? AppColors.primary : AppColors.surface,
                shape: BoxShape.circle,
              ),
              child: Icon(item.done ? Icons.check_rounded : item.icon,
                  size: 20, color: item.done ? AppColors.onPrimary : AppColors.ink),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.label.copyWith(
                      decoration: item.done ? TextDecoration.lineThrough : null,
                      decorationColor: AppColors.inkMuted,
                      color: item.done ? AppColors.inkMuted : AppColors.ink,
                    )),
                if (item.subtitle != null)
                  Text(item.subtitle!, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppText.caption),
              ]),
            ),
            if (item.trailing != null) ...[const SizedBox(width: AppSpacing.xs), item.trailing!],
          ]),
        ),
      ),
    );
  }
}

class _RailPainter extends CustomPainter {
  _RailPainter({required this.first, required this.last, required this.current, required this.done});

  final bool first;
  final bool last;
  final bool current;
  final bool done;

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2;
    final mid = (size.height - (last ? 0 : AppSpacing.sm)) / 2;
    final line = Paint()
      ..color = AppColors.outline
      ..strokeWidth = 1.5;
    canvas.drawLine(Offset(x, first ? mid : 0), Offset(x, last ? mid : size.height), line);
    if (current) {
      canvas.drawCircle(Offset(x, mid), 9, Paint()..color = AppColors.navDark);
      canvas.drawCircle(Offset(x, mid), 3.5, Paint()..color = AppColors.surface);
    } else {
      canvas.drawCircle(Offset(x, mid), 5, Paint()..color = done ? AppColors.primary : AppColors.tint);
    }
  }

  @override
  bool shouldRepaint(_RailPainter old) =>
      old.first != first || old.last != last || old.current != current || old.done != done;
}
