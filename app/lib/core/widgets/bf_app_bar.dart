import 'package:flutter/material.dart';

import '../motion/bf_pressable.dart';
import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import 'bf_bits.dart';
import 'bf_round_icon_button.dart';

/// What the round button on the left of the header does.
enum BfHeaderLeading { menu, drawer, back, close, none }

/// The header row of every screen: a round white button on the left (menu on main tabs,
/// back/close on pushed screens), the screen name next to it, and on the right optional
/// actions, a round bell and a round avatar.
///
/// It is a PreferredSizeWidget, so it can be a Scaffold's appBar, or sit at the top of a list.
class BfHeaderBar extends StatelessWidget implements PreferredSizeWidget {
  const BfHeaderBar({
    super.key,
    this.title,
    this.titleWidget,
    this.leading = BfHeaderLeading.back,
    this.onLeading,
    this.actions = const [],
    this.onBell,
    this.bellBadge = false,
    this.avatarName,
    this.onAvatar,
    this.safeTop = true,
  });

  final String? title;
  /// Replaces the title text (e.g. the Home logo); [title] still sets the semantic label.
  final Widget? titleWidget;
  final BfHeaderLeading leading;
  /// Default for back/close: pop the route. Required for menu.
  final VoidCallback? onLeading;
  final List<Widget> actions;
  final VoidCallback? onBell;
  /// A small purple dot on the bell (unread notifications).
  final bool bellBadge;
  /// When set, a round avatar with these initials is shown on the right.
  final String? avatarName;
  final VoidCallback? onAvatar;
  /// Adds the status-bar padding (true when used as a Scaffold appBar).
  final bool safeTop;

  static const double height = BfRoundIconButton.defaultSize + AppSpacing.md * 2;

  @override
  Size get preferredSize => const Size.fromHeight(height);

  @override
  Widget build(BuildContext context) {
    final leadingButton = switch (leading) {
      BfHeaderLeading.menu => BfRoundIconButton(
          icon: Icons.grid_view_rounded, tooltip: 'Menu', onPressed: onLeading),
      BfHeaderLeading.drawer => BfRoundIconButton(
          icon: Icons.menu_rounded,
          tooltip: 'Menu',
          onPressed: onLeading,
          size: AppSizes.headerMenuButton,
          iconSize: AppSizes.headerMenuIcon),
      BfHeaderLeading.back => BfBackButton(onPressed: onLeading),
      BfHeaderLeading.close => BfBackButton(icon: Icons.close_rounded, onPressed: onLeading),
      BfHeaderLeading.none => null,
    };
    final tab = leading == BfHeaderLeading.menu || leading == BfHeaderLeading.drawer;

    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen, vertical: AppSpacing.md),
      child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        if (leadingButton != null) ...[leadingButton, SizedBox(width: tab ? AppSpacing.xs : AppSpacing.sm)],
        Expanded(
          child: titleWidget ??
              (title == null
                  ? const SizedBox.shrink()
                  : Semantics(
                      header: true,
                      child: Text(
                        title!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tab ? AppText.label.copyWith(color: AppColors.inkMuted) : AppText.h3,
                      ),
                    )),
        ),
        for (final action in actions) ...[const SizedBox(width: AppSpacing.xs), action],
        if (onBell != null) ...[
          const SizedBox(width: AppSpacing.xs),
          BfRoundIconButton(
              icon: Icons.notifications_none_rounded, tooltip: 'Notifications', onPressed: onBell, badge: bellBadge),
        ],
        if (avatarName != null) ...[
          const SizedBox(width: AppSpacing.xs),
          Tooltip(
            message: 'Profile',
            child: BfPressable(
              onTap: onAvatar,
              semanticLabel: 'Open profile',
              child: BfAvatar(name: avatarName!.isEmpty ? '?' : avatarName!, size: BfRoundIconButton.defaultSize),
            ),
          ),
        ],
      ]),
    );
    return safeTop ? SafeArea(bottom: false, child: row) : row;
  }
}

/// Header for pushed screens: round back (or close) button and the screen title.
/// No back button when there is nothing to go back to.
PreferredSizeWidget bfAppBar(
  BuildContext context, {
  String? title,
  List<Widget>? actions,
  bool close = false,
}) {
  final canGoBack = Navigator.of(context).canPop();
  return BfHeaderBar(
    title: title,
    leading: !canGoBack ? BfHeaderLeading.none : (close ? BfHeaderLeading.close : BfHeaderLeading.back),
    actions: actions ?? const [],
  );
}
