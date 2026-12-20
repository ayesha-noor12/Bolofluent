import 'package:flutter/material.dart';

import '../../../core/navigation/bf_routes.dart';
import '../../../core/theme/app_accents.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../data/pronunciation_models.dart';
import '../data/pronunciation_repository.dart';
import '../widgets/marked_word.dart';
import 'pronunciation_result_screen.dart';

/// One drill: for each word — listen (normal / slow), record, see every sound marked.
/// "Try again" keeps the best score; "Next word" moves on.
class PronunciationDrillScreen extends StatefulWidget {
  const PronunciationDrillScreen({super.key, required this.sound, required this.repository});

  final PracticeSound sound;
  final PronunciationRepository repository;

  static const List<double> demoLevels = [0.3, 0.6, 0.9, 0.5, 0.8, 0.4, 0.7, 0.35, 0.6, 0.9, 0.5];

  @override
  State<PronunciationDrillScreen> createState() => _PronunciationDrillScreenState();
}

class _PronunciationDrillScreenState extends State<PronunciationDrillScreen> {
  late Future<List<DrillWord>> _future = widget.repository.drill(widget.sound.id);
  int _index = 0;
  int _attempt = 0;
  RecordPhase _phase = RecordPhase.idle;
  WordResult? _result;
  final Map<String, int> _best = {};

  void _reload() {
    final next = widget.repository.drill(widget.sound.id);
    setState(() {
      _future = next;
    });
  }

  Future<void> _onRecord(DrillWord word) async {
    if (_phase == RecordPhase.idle) {
      setState(() {
        _phase = RecordPhase.recording;
        _result = null;
      });
      return;
    }
    if (_phase != RecordPhase.recording) return;
    setState(() => _phase = RecordPhase.processing);
    try {
      final result = await widget.repository.assess(widget.sound.id, word, _attempt);
      if (!mounted) return;
      setState(() {
        _result = result;
        _attempt++;
        _phase = RecordPhase.idle;
        final old = _best[word.word] ?? 0;
        if (result.score > old) _best[word.word] = result.score;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _phase = RecordPhase.idle);
      showBfSnackBar(context, friendlyError(error));
    }
  }

  void _next(List<DrillWord> words) {
    if (_index + 1 >= words.length) {
      BfRoutes.fadeTo<void>(
        context,
        PronunciationResultScreen(summary: DrillSummary(sound: widget.sound, bestScores: _best)),
        replace: true,
      );
      return;
    }
    setState(() {
      _index++;
      _attempt = 0;
      _result = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Close',
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text('${widget.sound.symbol}  ${widget.sound.name}', style: AppText.h3),
      ),
      body: BfFutureView<List<DrillWord>>(
        future: _future,
        onRetry: _reload,
        builder: (context, words) {
          final word = words[_index];
          final result = _result;
          return SafeArea(
            top: false,
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
                child: Row(children: [
                  Expanded(child: BfProgressBar(value: (_index + (result != null ? 1 : 0)) / words.length)),
                  const SizedBox(width: AppSpacing.sm),
                  Text('Word ${_index + 1} of ${words.length}', style: AppText.caption.copyWith(color: AppColors.inkMuted)),
                ]),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.screen),
                  children: [
                    BfCard(
                      child: Column(children: [
                        if (result == null)
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text.rich(TextSpan(children: [
                              for (final p in word.parts)
                                TextSpan(
                                  text: p.text,
                                  style: AppText.display.copyWith(
                                    color: p.focus ? AppColors.accent : AppColors.ink,
                                    decoration: p.focus ? TextDecoration.underline : null,
                                    decorationColor: AppColors.accent,
                                  ),
                                ),
                            ])),
                          )
                        else
                          MarkedWord(result: result),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(word.ipa, style: AppText.bodyLg.copyWith(color: AppColors.inkMuted)),
                        const SizedBox(height: AppSpacing.md),
                        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          BfAudioButton(text: word.word, filled: true),
                          const SizedBox(width: AppSpacing.md),
                          BfAudioButton(text: word.word, slow: true),
                        ]),
                      ]),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (result == null)
                      BfToneBanner(tone: BfTone.info, title: 'How to say ${widget.sound.symbol}', message: widget.sound.tip)
                    else ...[
                      BfEntrance(
                        child: BfToneBanner(
                          tone: result.passed ? BfTone.correct : BfTone.warning,
                          title: result.passed ? 'Clear! ${result.score} / 100' : 'Getting there · ${result.score} / 100',
                          message: result.hint ?? 'Every sound was clear. Well done.',
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      MarkList(result: result),
                    ],
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 0, AppSpacing.screen, AppSpacing.md),
                child: Column(children: [
                  BfWaveform(
                    levels: PronunciationDrillScreen.demoLevels,
                    live: _phase == RecordPhase.recording,
                    height: 36,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    switch (_phase) {
                      RecordPhase.recording => 'Say "${word.word}", then tap to stop',
                      RecordPhase.processing => 'Checking each sound…',
                      RecordPhase.idle => result == null ? 'Listen, then tap the mic' : 'Tap the mic to try again',
                    },
                    style: AppText.caption.copyWith(color: AppColors.inkMuted),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  BfRecordButton(phase: _phase, onTap: () => _onRecord(word), size: 72),
                  if (result != null && _phase == RecordPhase.idle) ...[
                    const SizedBox(height: AppSpacing.sm),
                    BfPillButton(
                      label: _index + 1 >= words.length ? 'See results' : 'Next word',
                      variant: result.passed ? BfPillVariant.primary : BfPillVariant.outline,
                      accent: result.passed ? AppAccent.pronunciation : null,
                      onPressed: () => _next(words),
                    ),
                  ],
                ]),
              ),
            ]),
          );
        },
      ),
    );
  }
}
