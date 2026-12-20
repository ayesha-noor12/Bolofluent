import 'package:flutter/material.dart';

import '../../../core/theme/app_accents.dart';

/// What a notification is about, which also picks its icon, accent and where it opens.
enum NotificationKind { streak, lesson, writing, peer }

extension NotificationKindStyle on NotificationKind {
  IconData get icon => switch (this) {
        NotificationKind.streak => Icons.local_fire_department_rounded,
        NotificationKind.lesson => Icons.menu_book_rounded,
        NotificationKind.writing => Icons.edit_note_rounded,
        NotificationKind.peer => Icons.people_alt_rounded,
      };

  AppAccent get accent => switch (this) {
        NotificationKind.streak => AppAccent.reward,
        NotificationKind.lesson => AppAccent.vocabulary,
        NotificationKind.writing => AppAccent.writing,
        NotificationKind.peer => AppAccent.peers,
      };
}

/// One notification in the list.
class AppNotification {
  AppNotification({
    required this.id,
    required this.kind,
    required this.title,
    required this.message,
    required this.time,
    this.read = false,
  });

  final String id;
  final NotificationKind kind;
  final String title;
  final String message;
  final DateTime time;
  bool read;
}
