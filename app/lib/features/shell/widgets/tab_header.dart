import 'package:flutter/material.dart';

import '../../../core/navigation/bf_routes.dart';
import '../../../core/repositories.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/data/auth_actions.dart';
import '../../auth/data/auth_route.dart';
import '../../auth/data/auth_service.dart';
import '../../notifications/data/notifications_repository.dart';
import '../../notifications/screens/notifications_screen.dart';
import '../../profile/screens/profile_screen.dart';

/// The ONE header row shared by every main tab (Home, Learn, Practice, Peers, Progress):
/// ☰ opens this screen's drawer, the logo, a bell with an unread badge that opens
/// Notifications, and the learner's round avatar that opens Profile & Settings.
class TabHeader extends StatefulWidget {
  const TabHeader({super.key, this.name, this.auth, this.notifications});

  /// The learner's name for the avatar; read from the profile when not given.
  final String? name;
  /// Tests pass a fake; the app uses AuthService.instance.
  final AuthActions? auth;
  final DemoNotificationsRepository? notifications;

  /// The logged-in learner's name, or '' when it cannot be read (e.g. in tests).
  static String learnerName([AuthActions? auth]) {
    try {
      return profileName((auth ?? AuthService.instance).profileData);   // full_name, or Google's name
    } catch (_) {
      return '';
    }
  }

  @override
  State<TabHeader> createState() => _TabHeaderState();
}

class _TabHeaderState extends State<TabHeader> {
  late final DemoNotificationsRepository _notifications = widget.notifications ?? Repositories.notifications();

  @override
  void initState() {
    super.initState();
    _notifications.addListener(_onChange);
  }

  @override
  void dispose() {
    _notifications.removeListener(_onChange);
    super.dispose();
  }

  void _onChange() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    void openProfile() => BfRoutes.push(context, ProfileScreen(auth: widget.auth));
    return BfHeaderBar(
      titleWidget: const BfLogo(),
      leading: BfHeaderLeading.drawer,
      onLeading: () => Scaffold.of(context).openDrawer(),
      onBell: () => BfRoutes.push(context, NotificationsScreen(repository: _notifications)),
      bellBadge: _notifications.unreadCount > 0,
      avatarName: widget.name ?? TabHeader.learnerName(widget.auth),
      onAvatar: openProfile,
      safeTop: false,
    );
  }
}
