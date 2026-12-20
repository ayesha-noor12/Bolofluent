import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/widgets.dart';
import '../data/peer_models.dart';
import '../data/peer_repository.dart';

/// All past peer talks.
class PeerHistoryScreen extends StatefulWidget {
  const PeerHistoryScreen({super.key, required this.repository});

  final PeerRepository repository;

  @override
  State<PeerHistoryScreen> createState() => _PeerHistoryScreenState();
}

class _PeerHistoryScreenState extends State<PeerHistoryScreen> {
  late Future<List<PeerHistoryItem>> _future = widget.repository.history();

  void _reload() {
    final next = widget.repository.history();
    setState(() {
      _future = next;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: bfAppBar(context, title: 'Peer sessions'),
      body: BfFutureView<List<PeerHistoryItem>>(
        future: _future,
        onRetry: _reload,
        isEmpty: (items) => items.isEmpty,
        emptyTitle: 'No sessions yet',
        emptyMessage: 'Your talks with other learners will appear here.',
        builder: (context, items) => ListView.separated(
          padding: const EdgeInsets.all(AppSpacing.screen),
          itemCount: items.length,
          separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.xs),
          itemBuilder: (context, i) => BfEntrance(index: i, child: PeerHistoryTile(item: items[i])),
        ),
      ),
    );
  }
}

class PeerHistoryTile extends StatelessWidget {
  const PeerHistoryTile({super.key, required this.item});

  final PeerHistoryItem item;

  static String ago(DateTime when, DateTime now) {
    final days = DateTime(now.year, now.month, now.day).difference(DateTime(when.year, when.month, when.day)).inDays;
    return days <= 0 ? 'Today' : (days == 1 ? 'Yesterday' : '$days days ago');
  }

  @override
  Widget build(BuildContext context) {
    return BfCard(
      padding: EdgeInsets.zero,
      child: BfListTile(
        icon: Icons.people_alt_outlined,
        title: '${item.scenarioTitle} with ${item.partnerName.split(' ').first}',
        subtitle: '${ago(item.when, DateTime.now())} · ${item.minutes} min',
        trailing: BfChip(label: '${item.overall}'),
      ),
    );
  }
}
