import 'package:flutter/material.dart';

import '../../../core/navigation/bf_routes.dart';
import '../../../core/repositories.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../../learning/screens/journey_screen.dart';
import '../../peers/screens/peers_screen.dart';
import '../../progress/screens/challenges_screen.dart';
import '../../writing/writing_history_screen.dart';
import '../data/notification_models.dart';
import '../data/notifications_repository.dart';

/// What the bell opens: streak reminders, unlocked lessons, writing feedback and peer
/// requests, newest first, with a read/unread dot. Tapping one marks it read and opens the
/// related screen.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key, this.repository});

  final DemoNotificationsRepository? repository;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late final DemoNotificationsRepository _repository = widget.repository ?? Repositories.notifications();

  void _open(AppNotification n) {
    _repository.markRead(n.id);
    final page = switch (n.kind) {
      NotificationKind.streak => const ChallengesScreen(),
      NotificationKind.lesson => const JourneyScreen(),
      NotificationKind.writing => const WritingHistoryScreen(),
      NotificationKind.peer => const PeersScreen(),
    };
    BfRoutes.push(context, page);
  }

  String _when(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _repository,
      builder: (context, _) {
        final items = _repository.items();
        return Scaffold(
          appBar: bfAppBar(context, title: 'Notifications'),
          body: items.isEmpty
              ? const BfEmptyState(
                  title: 'No notifications yet',
                  message: 'We will let you know about your streak, new lessons and feedback here.',
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.screen),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.xs),
                  itemBuilder: (context, i) {
                    final n = items[i];
                    return BfCard(
                      onTap: () => _open(n),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                        BfIconBubble(n.kind.icon, accent: n.kind.accent),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(children: [
                              Expanded(child: Text(n.title, style: AppText.label)),
                              Text(_when(n.time), style: AppText.caption),
                            ]),
                            const SizedBox(height: 2),
                            Text(n.message, style: AppText.bodySm, maxLines: 2, overflow: TextOverflow.ellipsis),
                          ]),
                        ),
                        if (!n.read) ...[
                          const SizedBox(width: AppSpacing.xs),
                          Container(
                            width: 10,
                            height: 10,
                            decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                          ),
                        ],
                      ]),
                    );
                  },
                ),
        );
      },
    );
  }
}
