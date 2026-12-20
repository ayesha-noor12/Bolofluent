import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import 'writing_models.dart';

/// SRDS UC-04: errors in rose (red family), warnings in amber. Always shown with an icon and a word too.
Color issueColor(WritingIssue issue) => issue.isError ? AppColors.error : AppColors.warning;

/// Shows the learner's text with tappable wavy underlines under each issue.
class HighlightedText extends StatefulWidget {
  const HighlightedText({
    super.key,
    required this.text,
    required this.issues,
    required this.onIssueTap,
  });

  final String text;
  final List<WritingIssue> issues;
  final void Function(WritingIssue issue) onIssueTap;

  @override
  State<HighlightedText> createState() => _HighlightedTextState();
}

class _HighlightedTextState extends State<HighlightedText> {
  // Tap detectors for underlined parts. They must be disposed to avoid memory leaks.
  final List<TapGestureRecognizer> _recognizers = [];

  void _clearRecognizers() {
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    _recognizers.clear();
  }

  @override
  void dispose() {
    _clearRecognizers();
    super.dispose();
  }

  /// Cut the text into pieces: normal text, underlined issue, normal text, ...
  List<TextSpan> _buildSpans() {
    _clearRecognizers();
    final text = widget.text;
    final spans = <TextSpan>[];
    final sorted = [...widget.issues]..sort((a, b) => a.offset.compareTo(b.offset));
    var position = 0;   // how far into the text we have already added

    for (final issue in sorted) {
      final start = issue.offset;
      final end = issue.offset + issue.length;
      // Skip issues that overlap an earlier one, are empty, or point outside the text
      if (start < position || issue.length == 0 || end > text.length) continue;

      if (start > position) {
        spans.add(TextSpan(text: text.substring(position, start)));     // normal text
      }

      final recognizer = TapGestureRecognizer()..onTap = () => widget.onIssueTap(issue);
      _recognizers.add(recognizer);
      final color = issueColor(issue);
      spans.add(TextSpan(
        text: text.substring(start, end),                                 // the mistake
        recognizer: recognizer,
        style: TextStyle(
          decoration: TextDecoration.underline,
          decorationStyle: TextDecorationStyle.wavy,
          decorationColor: color,
          decorationThickness: 2,
          backgroundColor: color.withValues(alpha: 0.12),
        ),
      ));
      position = end;
    }

    if (position < text.length) {
      spans.add(TextSpan(text: text.substring(position)));                 // the rest
    }
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    return Text.rich(TextSpan(style: AppText.bodyLg.copyWith(height: 1.7), children: _buildSpans()));
  }
}