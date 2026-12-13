import 'package:flutter/material.dart';

import 'highlighted_text.dart';
import 'writing_models.dart';

/// Bottom sheet with details of one issue (opened by tapping an underline or a list item).
void showIssueSheet(BuildContext context, WritingIssue issue, String text) {
  final end = (issue.offset + issue.length).clamp(0, text.length);
  final wrongText = text.substring(issue.offset.clamp(0, text.length), end);
  final color = issueColor(issue);

  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (_) => Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(issue.isError ? Icons.error : Icons.warning_amber, color: color),
            const SizedBox(width: 8),
            Text('${issue.isError ? 'Error' : 'Warning'} · ${issue.category}',
                style: TextStyle(color: color, fontWeight: FontWeight.bold)),
          ]),
          const SizedBox(height: 16),
          Text('"$wrongText"',
              style: const TextStyle(fontSize: 18, decoration: TextDecoration.lineThrough)),
          if (issue.suggestion != null)
            Text('→ ${issue.suggestion}',
                style: const TextStyle(
                    fontSize: 18, color: Colors.green, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Text(issue.message),
        ],
      ),
    ),
  );
}

class WritingResultScreen extends StatelessWidget {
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
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Your feedback'),
          bottom: const TabBar(tabs: [Tab(text: 'Feedback'), Tab(text: 'Corrected text')]),
        ),
        body: TabBarView(children: [_feedbackTab(context), _correctedTab(context)]),
      ),
    );
  }

  Widget _summary(BuildContext context) {
    return Row(
      children: [
        Text('${result.score}', style: Theme.of(context).textTheme.displaySmall),
        const Text(' / 100'),
        const Spacer(),
        Wrap(spacing: 6, children: [
          Chip(label: Text('Level ${result.estimatedLevel}')),
          Chip(
            avatar: const Icon(Icons.error, color: Colors.red, size: 18),
            label: Text('${result.errorCount}'),
          ),
          Chip(
            avatar: Icon(Icons.warning_amber, color: Colors.amber.shade800, size: 18),
            label: Text('${result.warningCount}'),
          ),
        ]),
      ],
    );
  }

  Widget _feedbackTab(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _summary(context),
        const SizedBox(height: 8),
        Text('Topic: $topic', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: HighlightedText(
              text: text,
              issues: result.issues,
              onIssueTap: (issue) => showIssueSheet(context, issue, text),
            ),
          ),
        ),
        const SizedBox(height: 4),
        const Text('Tap an underlined part to see the fix.', style: TextStyle(fontSize: 12)),
        const SizedBox(height: 16),
        if (result.issues.isEmpty) const Text('No mistakes found. Great job! 🎉'),
        ...result.issues.map((issue) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(issue.isError ? Icons.error : Icons.warning_amber,
                  color: issueColor(issue)),
              title: Text(issue.message),
              subtitle: Text(issue.suggestion == null
                  ? issue.category
                  : '${issue.category} · Fix: ${issue.suggestion}'),
              onTap: () => showIssueSheet(context, issue, text),
            )),
      ],
    );
  }

  Widget _correctedTab(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Corrected text', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: SelectableText(result.correctedText, style: const TextStyle(height: 1.6)),
          ),
        ),
        const SizedBox(height: 16),
        Text('Your original text', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Text(text, style: const TextStyle(height: 1.6)),
      ],
    );
  }
}