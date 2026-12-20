import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/navigation/bf_routes.dart';
import '../../core/theme/app_accents.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/widgets.dart';
import 'writing_models.dart';
import 'writing_repository.dart';
import 'writing_result_screen.dart';

// Same limits as the backend config (the backend still checks again — never trust only the app).
const int minWords = 30;
const int maxWords = 300;
final RegExp _wordPattern = RegExp(r"[A-Za-z0-9']+");   // same rule as backend count_words

int countWords(String text) => _wordPattern.allMatches(text).length;

/// Writing practice, step 2 (REAL backend): the editor with a live word counter.
/// "Check my writing" saves and checks the text, then opens the feedback.
class WritingEditorScreen extends StatefulWidget {
  const WritingEditorScreen({super.key, required this.topic, this.topicId, this.checkText});

  final String topic;

  /// Set when the topic came from "Random topic"; null = the learner typed their own.
  final int? topicId;

  /// Tests pass a fake checker; the real app saves through the repository.
  final Future<WritingResult> Function(String text)? checkText;

  @override
  State<WritingEditorScreen> createState() => _WritingEditorScreenState();
}

class _WritingEditorScreenState extends State<WritingEditorScreen> {
  final _controller = TextEditingController();
  bool _checking = false;

  int get _words => countWords(_controller.text);
  bool get _canSubmit => !_checking && _words >= minWords && _words <= maxWords;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Checks and saves to history: demo feedback, or POST /writing/submissions with the backend on.
  Future<WritingResult> _saveAndCheck(String text) => writingRepository().submit(
        text: text,
        topicId: widget.topicId,
        topicText: widget.topicId == null ? widget.topic : null,
      );

  Future<void> _submit() async {
    setState(() => _checking = true);
    final check = widget.checkText ?? _saveAndCheck;
    try {
      final result = await check(_controller.text);
      if (!mounted) return;
      BfRoutes.push(context, WritingResultScreen(topic: widget.topic, text: _controller.text, result: result));
    } on ApiException catch (error) {
      // SRDS 3.3.1: problems shown at the bottom with a Retry button
      if (mounted) showBfSnackBar(context, error.message, onRetry: _submit);
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  (IconData, Color, String) get _counter {
    if (_words < minWords) return (Icons.edit_rounded, AppColors.inkMuted, '$_words words · write at least $minWords');
    if (_words > maxWords) return (Icons.error_rounded, AppColors.error, '$_words words · too long, maximum is $maxWords');
    return (Icons.check_circle_rounded, AppColors.success, '$_words words · good length');
  }

  @override
  Widget build(BuildContext context) {
    final (icon, color, text) = _counter;
    return Scaffold(
      appBar: bfAppBar(context, title: 'Write'),
      body: SafeArea(
        child: Stack(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.md),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(AppRadius.lg)),
                child: Row(children: [
                  const BfIconBubble(Icons.lightbulb_outline_rounded),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: Text(widget.topic, style: AppText.label)),
                ]),
              ),
              const SizedBox(height: AppSpacing.sm),
              Expanded(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: MediaQuery.sizeOf(context).height * 0.45),
                  child: TextField(
                    controller: _controller,
                    maxLines: null,
                    expands: true,
                    enabled: !_checking,
                    textAlignVertical: TextAlignVertical.top,
                    keyboardType: TextInputType.multiline,
                    textCapitalization: TextCapitalization.sentences,
                    style: AppText.bodyLg,
                    decoration: InputDecoration(
                      hintText: 'Start writing here…',
                      filled: true,
                      fillColor: AppColors.surface,
                      contentPadding: const EdgeInsets.all(AppSpacing.md),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        borderSide: const BorderSide(color: AppColors.outline),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        borderSide: const BorderSide(color: AppColors.outline),
                      ),
                      disabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        borderSide: const BorderSide(color: AppColors.outline),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                      ),
                    ),
                    onChanged: (_) => setState(() {}),     // redraw → counter updates live
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Semantics(
                liveRegion: true,
                child: Row(children: [
                  Icon(icon, size: 18, color: color),
                  const SizedBox(width: AppSpacing.xxs),
                  Expanded(child: Text(text, style: AppText.caption.copyWith(color: color))),
                ]),
              ),
              const SizedBox(height: AppSpacing.xs),
              BfProgressBar(value: _words / minWords, accent: AppAccent.writing, semanticLabel: '$_words of $minWords words'),
              const SizedBox(height: AppSpacing.md),
              BfPillButton(
                label: 'Check my writing',
                icon: Icons.spellcheck_rounded,
                accent: AppAccent.writing,
                loading: _checking,
                onPressed: _canSubmit ? _submit : null,
              ),
            ]),
          ),
          if (_checking)
            Positioned.fill(
              child: ColoredBox(
                color: AppColors.background.withValues(alpha: 0.92),
                child: const BfLoadingMascot(message: 'Reading your writing…'),
              ),
            ),
        ]),
      ),
    );
  }
}
