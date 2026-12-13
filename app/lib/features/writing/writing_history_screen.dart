import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import 'writing_models.dart';
import 'writing_repository.dart';
import 'writing_result_screen.dart';

/// Past submissions, newest first (SRDS: learners can review earlier feedback).
class WritingHistoryScreen extends StatefulWidget {
  const WritingHistoryScreen({super.key, this.repository});

  final WritingRepository? repository;

  @override
  State<WritingHistoryScreen> createState() => _WritingHistoryScreenState();
}

class _WritingHistoryScreenState extends State<WritingHistoryScreen> {
  late final WritingRepository _repository = widget.repository ?? WritingRepository();
  late Future<List<SubmissionSummary>> _future = _repository.history();
  bool _opening = false;

  Future<void> _refresh() async {
    final next = _repository.history();
    setState(() => _future = next);
    await next;
  }

  Future<void> _open(SubmissionSummary item) async {
    if (_opening) return;
    setState(() => _opening = true);
    try {
      final detail = await _repository.submission(item.submissionId);
      if (!mounted) return;
      await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => WritingResultScreen(
            topic: detail.topic, text: detail.text, result: detail.result),
      ));
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  String _date(DateTime d) =>
      '${d.day}/${d.month}/${d.year}  ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  Color _scoreColor(int score) =>
      score >= 80 ? Colors.green : (score >= 50 ? Colors.orange : Colors.red);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My writing history'),
        bottom: _opening
            ? const PreferredSize(
                preferredSize: Size.fromHeight(4), child: LinearProgressIndicator())
            : null,
      ),
      body: FutureBuilder<List<SubmissionSummary>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            final error = snapshot.error;
            return Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(error is ApiException ? error.message : 'Something went wrong.'),
                const SizedBox(height: 8),
                FilledButton(onPressed: _refresh, child: const Text('Retry')),
              ]),
            );
          }
          final items = snapshot.data!;
          return RefreshIndicator(
            onRefresh: _refresh,
            child: items.isEmpty
                ? ListView(children: const [
                    SizedBox(height: 120),
                    Icon(Icons.edit_note, size: 64),
                    SizedBox(height: 8),
                    Text('No writing yet. Your checked writing will appear here.',
                        textAlign: TextAlign.center),
                  ])
                : ListView.separated(
                    padding: const EdgeInsets.all(8),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: _scoreColor(item.score).withValues(alpha: 0.15),
                          child: Text('${item.score}',
                              style: TextStyle(
                                  color: _scoreColor(item.score), fontWeight: FontWeight.bold)),
                        ),
                        title: Text(item.topic, maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: Text('${_date(item.createdAt)} · '
                            '${item.errorCount} errors · ${item.warningCount} warnings'),
                        trailing: Chip(label: Text(item.estimatedLevel)),
                        onTap: () => _open(item),
                      );
                    },
                  ),
          );
        },
      ),
    );
  }
}