import 'package:flutter/material.dart';

import '../../../core/widgets/widgets.dart';

/// Home's hero: the big purple "Learn English with AI." with a status pill, and a friendly
/// greeting under it ("Good morning, Sara").
class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key, required this.name, this.status, this.now});

  final String name;
  final String? status;
  final DateTime? now;

  static String greeting(DateTime time) {
    final hour = time.hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final first = name.trim().split(RegExp(r'\s+')).first;
    final hello = greeting(now ?? DateTime.now());
    return BfHeroTitle(
      'Learn English\nwith AI.',
      status: status,
      subtitle: first.isEmpty ? '$hello!' : '$hello, $first!',
    );
  }
}
