import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/widgets.dart';
import '../data/speaking_models.dart';
import '../data/speaking_repository.dart';

/// Past AI conversations with their overall score.
class SpeakingHistoryScreen extends StatefulWidget {
  const SpeakingHistoryScreen({super.key, required this.repository});

  final SpeakingRepository repository;

  @override
  State<SpeakingHistoryScreen> createState() => _SpeakingHistoryScreenState();
}

class _SpeakingHistoryScreenState extends State<SpeakingHistoryScreen> {
  late Future<List<SpeakingSessionSummary>> _future = widget.repository.history();

  void _reload() {
    final next = widget.repository.history();
    setState(() {
      _future = next;
    });
  }

  static String _ago(DateTime when) {
    final days = DateTime.now().difference(when).inDays;
    return days == 0 ? 'Today' : (days == 1 ? 'Yesterday' : '$days days ago');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: bfAppBar(context, title: 'Speaking history'),
      body: BfFutureView<List<SpeakingSessionSummary>>(
        future: _future,
        onRetry: _reload,
        isEmpty: (items) => items.isEmpty,
        emptyTitle: 'No conversations yet',
        emptyMessage: 'Your AI conversations and scores will appear here.',
        builder: (context, items) => ListView.separated(
          padding: const EdgeInsets.all(AppSpacing.screen),
          itemCount: items.length,
          separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.xs),
          itemBuilder: (context, i) {
            final s = items[i];
            return BfCard(
              padding: EdgeInsets.zero,
              child: BfListTile(
                icon: Icons.forum_rounded,
                title: s.title,
                subtitle: '${_ago(s.when)} · ${s.minutes} min',
                trailing: BfChip(label: '${s.overall}'),
              ),
            );
          },
        ),
      ),
    );
  }
}
