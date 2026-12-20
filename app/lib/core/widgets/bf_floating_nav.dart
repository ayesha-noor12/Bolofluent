import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../theme/app_radius.dart';
import '../theme/app_shadows.dart';
import '../theme/app_spacing.dart';

/// One tab of the bottom navigation. The label is never drawn; it is read by screen readers
/// and shown as a tooltip on long-press.
class NavItem {
  const NavItem({required this.icon, required this.label});
  final IconData icon;
  final String label;
}

/// Floating dark navigation pill: 72 px tall, radius 40, holding round 52 px icon buttons.
/// The active one is a purple circle with a white icon. Icons only, no labels.
class BfFloatingNav extends StatelessWidget {
  const BfFloatingNav({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onSelected,
  });

  final List<NavItem> items;
  final int currentIndex;
  final ValueChanged<int> onSelected;

  static const double height = 72;
  static const double margin = AppSpacing.md;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      decoration: BoxDecoration(
        color: AppColors.navDark,
        borderRadius: BorderRadius.circular(AppRadius.nav),
        boxShadow: AppShadows.lifted,
      ),
      child: Row(children: [
        for (var i = 0; i < items.length; i++)
          Expanded(
            child: _NavButton(
              item: items[i],
              active: i == currentIndex,
              onTap: () => onSelected(i),
            ),
          ),
      ]),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({required this.item, required this.active, required this.onTap});

  final NavItem item;
  final bool active;
  final VoidCallback onTap;

  static const double _size = 52;
  static const double _iconSize = 24;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: active,
      label: item.label,
      excludeSemantics: true,
      child: Tooltip(
        message: item.label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: LayoutBuilder(builder: (context, box) {
            // Always round, never wider than the slot (5 tabs on a 320 px phone still fit).
            final size = math.min(_size, box.maxWidth - 4);
            return Center(
              child: AnimatedContainer(
                duration: AppMotion.base,
                curve: AppMotion.standard,
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color: active ? AppColors.primary : AppColors.navItem,
                  shape: BoxShape.circle,
                  boxShadow: active
                      ? const [BoxShadow(color: Color(0x667C5CFC), blurRadius: 18, offset: Offset(0, 6))]
                      : null,
                ),
                child: AnimatedScale(
                  duration: AppMotion.base,
                  curve: AppMotion.pop,
                  scale: active ? 1.08 : 1,
                  child: Icon(item.icon, size: _iconSize, color: active ? AppColors.onPrimary : AppColors.onNav),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}
