import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/navigation/bf_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/widgets.dart';
import 'writing_models.dart';
import 'writing_repository.dart';
import 'writing_result_screen.dart';

/// Past submissions, newest first (REAL backend; SRDS: learners can review earlier feedback).
class WritingHistoryScreen extends StatefulWidget {
  const WritingHistoryScreen({super.key, this.repository});

  final WritingRepository? repository;

  @override
  State<WritingHistoryScreen> createState() => _WritingHistoryScreenState();
}

class _WritingHistoryScreenState extends State<WritingHistoryScreen> {
  late final WritingRepository _repository = widget.repository ?? writingRepository();
  late Future<List<SubmissionSummary>> _future = _repository.history();
  int? _opening;

  Future<void> _refresh() async {
    final next = _repository.history();
    setState(() => _future = next);
    try {
      await next;
    } catch (_) {
      // shown by the error state
    }
  }

  Future<void> _open(SubmissionSummary item) async {
    if (_opening != null) return;
    setState(() => _opening = item.submissionId);
    try {
      final detail = await _repository.submission(item.submissionId);
      if (!mounted) return;
      await BfRoutes.push(context, WritingResultScreen(topic: detail.topic, text: detail.text, result: detail.result));
    } on ApiException catch (error) {
      if (mounted) showBfSnackBar(context, error.message, onRetry: () => _open(item));
    } finally {
      if (mounted) setState(() => _opening = null);
    }
  }

  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  String _date(DateTime d) =>
      '${d.day} ${_months[d.month - 1]} ${d.year} · ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: bfAppBar(context, title: 'My writing history'),
      body: BfFutureView<List<SubmissionSummary>>(
        future: _future,
        onRetry: _refresh,
        isEmpty: (items) => items.isEmpty,
        emptyTitle: 'No writing yet',
        emptyMessage: 'Your checked writing will appear here.',
        emptyActionLabel: 'Back',
        onEmptyAction: () => Navigator.of(context).maybePop(),
        builder: (context, items) => RefreshIndicator(
          onRefresh: _refresh,
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.xxl),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.xs),
            itemBuilder: (context, index) {
              final item = items[index];
              return BfEntrance(
                index: index,
                child: BfCard(
                  onTap: () => _open(item),
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(children: [
                    _ScoreBadge(score: item.score, busy: _opening == item.submissionId),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(item.topic, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.label),
                        Text(_date(item.createdAt), style: AppText.caption.copyWith(color: AppColors.inkMuted)),
                        Text('${item.errorCount} errors · ${item.warningCount} warnings',
                            style: AppText.caption.copyWith(color: AppColors.inkMuted)),
                      ]),
                    ),
                    BfLevelBadge(item.estimatedLevel),
                  ]),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ScoreBadge extends StatelessWidget {
  const _ScoreBadge({required this.score, required this.busy});

  final int score;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: score >= 50 ? AppColors.tintSoft : AppColors.errorBg,
        shape: BoxShape.circle,
      ),
      child: busy
          ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
          : Text('$score', style: AppText.label.copyWith(color: score >= 50 ? AppColors.accent : AppColors.error)),
    );
  }
}
