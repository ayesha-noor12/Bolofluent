import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/widgets.dart';
import 'highlighted_text.dart';
import 'writing_models.dart';

/// Bottom sheet with details of one issue (opened by tapping an underline or a list item).
void showIssueSheet(BuildContext context, WritingIssue issue, String text) {
  final end = (issue.offset + issue.length).clamp(0, text.length);
  final wrongText = text.substring(issue.offset.clamp(0, text.length), end);
  final color = issueColor(issue);

  showBfSheet<void>(
    context,
    builder: (_) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Icon(issue.isError ? Icons.error_rounded : Icons.warning_amber_rounded, color: color),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text('${issue.isError ? 'Error' : 'Warning'} · ${issue.category}',
                style: AppText.label.copyWith(color: color)),
          ),
        ]),
        const SizedBox(height: AppSpacing.md),
        Text('"$wrongText"',
            style: AppText.h3.copyWith(decoration: TextDecoration.lineThrough, color: AppColors.inkMuted)),
        if (issue.suggestion != null)
          Text('→ ${issue.suggestion}', style: AppText.h3.copyWith(color: AppColors.success)),
        const SizedBox(height: AppSpacing.sm),
        Text(issue.message, style: AppText.body),
      ],
    ),
  );
}

enum _Tab { feedback, corrected }

/// Writing feedback (REAL data): score, level, error/warning counts, the text with tappable
/// underlines, the list of issues, and the corrected text.
class WritingResultScreen extends StatefulWidget {
  const WritingResultScreen({
    super.key,
    required this.topic,
    required this.text,
    required this.result,
  });

  final String topic;
  final String text;
  final WritingResult result;

  @override
  State<WritingResultScreen> createState() => _WritingResultScreenState();
}

class _WritingResultScreenState extends State<WritingResultScreen> {
  _Tab _tab = _Tab.feedback;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: bfAppBar(context, title: 'Your feedback'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.xxl),
        children: [
          _Summary(result: widget.result),
          const SizedBox(height: AppSpacing.md),
          BfSegmented<_Tab>(
            options: _Tab.values,
            selected: _tab,
            onChanged: (tab) => setState(() => _tab = tab),
            labelOf: (tab) => tab == _Tab.feedback ? 'Feedback' : 'Corrected text',
          ),
          const SizedBox(height: AppSpacing.md),
          ...(_tab == _Tab.feedback ? _feedback(context) : _corrected()),
        ],
      ),
    );
  }

  List<Widget> _feedback(BuildContext context) {
    final r = widget.result;
    return [
      Text('Topic: ${widget.topic}', style: AppText.labelSm.copyWith(color: AppColors.inkMuted)),
      const SizedBox(height: AppSpacing.xs),
      BfCard(
        child: HighlightedText(
          text: widget.text,
          issues: r.issues,
          onIssueTap: (issue) => showIssueSheet(context, issue, widget.text),
        ),
      ),
      const SizedBox(height: AppSpacing.xs),
      Text('Tap an underlined part to see the fix.', style: AppText.caption.copyWith(color: AppColors.inkMuted)),
      const SizedBox(height: AppSpacing.lg),
      if (r.issues.isEmpty)
        const BfToneBanner(tone: BfTone.correct, title: 'No mistakes found', message: 'Great job! Try a longer text next time.'),
      for (final (i, issue) in r.issues.indexed)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.xs),
          child: BfEntrance(
            index: i,
            child: BfCard(
              padding: EdgeInsets.zero,
              child: BfListTile(
                icon: issue.isError ? Icons.error_rounded : Icons.warning_amber_rounded,
                title: issue.message,
                subtitle: issue.suggestion == null ? issue.category : '${issue.category} · Fix: ${issue.suggestion}',
                onTap: () => showIssueSheet(context, issue, widget.text),
              ),
            ),
          ),
        ),
    ];
  }

  List<Widget> _corrected() => [
        BfCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.check_circle_rounded, color: AppColors.success),
              const SizedBox(width: AppSpacing.xs),
              Expanded(child: Text('Corrected text', style: AppText.label.copyWith(color: AppColors.success))),
            ]),
            const SizedBox(height: AppSpacing.sm),
            SelectableText(widget.result.correctedText, style: AppText.bodyLg.copyWith(height: 1.7)),
          ]),
        ),
        const SizedBox(height: AppSpacing.md),
        Text('YOUR ORIGINAL TEXT', style: AppText.overline.copyWith(color: AppColors.inkMuted)),
        const SizedBox(height: AppSpacing.xs),
        Text(widget.text, style: AppText.body.copyWith(height: 1.6, color: AppColors.inkMuted)),
      ];
}

class _Summary extends StatelessWidget {
  const _Summary({required this.result});

  final WritingResult result;

  @override
  Widget build(BuildContext context) {
    return BfCard(
      child: Row(children: [
        BfProgressRing(
          value: result.score / 100,
          size: 96,
          label: '${result.score}',
          caption: '/ 100',
          semanticLabel: 'Score ${result.score} of 100',
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Wraps the badge under the caption when the column is narrow.
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xxs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('Estimated level', style: AppText.caption.copyWith(color: AppColors.inkMuted)),
                BfLevelBadge(result.estimatedLevel),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            _Count(icon: Icons.error_rounded, color: AppColors.error, bg: AppColors.errorBg,
                text: '${result.errorCount} ${result.errorCount == 1 ? 'error' : 'errors'}'),
            const SizedBox(height: AppSpacing.xxs),
            _Count(icon: Icons.warning_amber_rounded, color: AppColors.warning, bg: AppColors.warningBg,
                text: '${result.warningCount} ${result.warningCount == 1 ? 'warning' : 'warnings'}'),
            const SizedBox(height: AppSpacing.xxs),
            Text('${result.wordCount} words', style: AppText.caption.copyWith(color: AppColors.inkMuted)),
          ]),
        ),
      ]),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count({required this.icon, required this.color, required this.bg, required this.text});

  final IconData icon;
  final Color color;
  final Color bg;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs, vertical: 2),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(AppRadius.pill)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: AppSpacing.xxs),
        Flexible(
          child: Text(text,
              maxLines: 1, overflow: TextOverflow.ellipsis,
              style: AppText.labelSm.copyWith(color: color)),
        ),
      ]),
    );
  }
}
