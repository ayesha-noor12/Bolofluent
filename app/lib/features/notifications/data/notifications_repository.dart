import 'package:flutter/foundation.dart';

import 'notification_models.dart';

/// Demo notifications: no backend yet, so this is the only repository. Marking one read
/// notifies listeners, so the bell's unread badge updates at once.
class DemoNotificationsRepository extends ChangeNotifier {
  DemoNotificationsRepository({DateTime Function()? now}) : _now = now ?? DateTime.now;

  final DateTime Function() _now;

  late final List<AppNotification> _items = [
    AppNotification(
      id: 'streak',
      kind: NotificationKind.streak,
      title: 'Keep your streak going!',
      message: "You haven't practised today — a quick lesson keeps your streak alive.",
      time: _now().subtract(const Duration(hours: 1)),
    ),
    AppNotification(
      id: 'lesson',
      kind: NotificationKind.lesson,
      title: 'New lesson unlocked',
      message: 'You finished the last one — the next lesson in your level is ready.',
      time: _now().subtract(const Duration(hours: 5)),
    ),
    AppNotification(
      id: 'writing',
      kind: NotificationKind.writing,
      title: 'Writing feedback ready',
      message: 'Your last submission has been checked — see your score and corrections.',
      time: _now().subtract(const Duration(hours: 20)),
      read: true,
    ),
    AppNotification(
      id: 'peer',
      kind: NotificationKind.peer,
      title: 'A peer wants to practise',
      message: 'Someone at your level is free now for a role-play conversation.',
      time: _now().subtract(const Duration(days: 1)),
    ),
  ];

  List<AppNotification> items() => List.unmodifiable(_items);

  int get unreadCount => _items.where((n) => !n.read).length;

  void markRead(String id) {
    final item = _items.where((n) => n.id == id).firstOrNull;
    if (item == null || item.read) return;
    item.read = true;
    notifyListeners();
  }
}
