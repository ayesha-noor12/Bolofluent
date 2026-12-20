import 'package:flutter/material.dart';

import '../../../core/navigation/bf_routes.dart';
import '../../../core/theme/app_accents.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../data/pronunciation_models.dart';
import '../data/pronunciation_repository.dart';
import 'pronunciation_drill_screen.dart';

/// Pronunciation coach: the learner's sounds, weakest first, with progress since last week.
class PronunciationHomeScreen extends StatefulWidget {
  const PronunciationHomeScreen({super.key, this.repository});

  final PronunciationRepository? repository;

  @override
  State<PronunciationHomeScreen> createState() => _PronunciationHomeScreenState();
}

class _PronunciationHomeScreenState extends State<PronunciationHomeScreen> {
  late final PronunciationRepository _repository = widget.repository ?? pronunciationRepository();
  late Future<List<PracticeSound>> _future = _repository.sounds();

  void _reload() {
    final next = _repository.sounds();
    setState(() {
      _future = next;
    });
  }

  void _open(PracticeSound sound) =>
      BfRoutes.pushFullScreen<void>(context, PronunciationDrillScreen(sound: sound, repository: _repository));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: bfAppBar(context, title: 'Pronunciation coach'),
      body: BfFutureView<List<PracticeSound>>(
        future: _future,
        onRetry: _reload,
        isEmpty: (s) => s.isEmpty,
        emptyTitle: 'No sounds yet',
        emptyMessage: 'Finish a speaking task and we will find the sounds to train.',
        builder: (context, sounds) {
          final average = (sounds.map((s) => s.score).reduce((a, b) => a + b) / sounds.length).round();
          final weakest = sounds.first;
          return ListView(
            padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.xxl),
            children: [
              BfHeroTitle('Sound clear,\nfeel confident.', status: 'Clarity $average / 100'),
              const SizedBox(height: AppSpacing.section),
              BfFeatureCard(
                icon: Icons.graphic_eq_rounded,
                accent: AppAccent.pronunciation,
                heading: 'Train ${weakest.symbol} next',
                subtitle: 'It is your hardest sound right now. Short drills help most.',
                status: '${weakest.score} / 100',
                actionTooltip: 'Start drill',
                onTap: () => _open(weakest),
                child: BfProgressBar(
                    value: weakest.score / 100, accent: AppAccent.pronunciation, semanticLabel: '${weakest.name} ${weakest.score} of 100'),
              ),
              const SizedBox(height: AppSpacing.section),
              const BfSectionHeader(overline: 'YOUR SOUNDS', title: 'Weakest first'),
              const SizedBox(height: AppSpacing.sm),
              for (final (i, s) in sounds.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: BfEntrance(index: i, child: SoundCard(sound: s, onTap: () => _open(s))),
                ),
            ],
          );
        },
      ),
    );
  }
}

class SoundCard extends StatelessWidget {
  const SoundCard({super.key, required this.sound, required this.onTap});

  final PracticeSound sound;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final up = sound.change >= 0;
    return BfCard(
      onTap: onTap,
      child: Row(children: [
        Container(
          width: 52,
          height: 52,
          alignment: Alignment.center,
          decoration: const BoxDecoration(color: AppColors.tintSoft, shape: BoxShape.circle),
          child: FittedBox(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xxs),
              child: Text(sound.symbol, style: AppText.h3.copyWith(color: AppColors.accent)),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(sound.name, style: AppText.label)),
              Text('${sound.score}', style: AppText.label.copyWith(color: AppColors.accent)),
            ]),
            const SizedBox(height: AppSpacing.xxs),
            BfProgressBar(value: sound.score / 100, semanticLabel: '${sound.name} ${sound.score} of 100'),
            const SizedBox(height: AppSpacing.xxs),
            Row(children: [
              Icon(up ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                  size: 16, color: up ? AppColors.success : AppColors.error),
              const SizedBox(width: AppSpacing.xxs),
              Flexible(
                child: Text(up ? '+${sound.change} this week' : '${sound.change} this week',
                    style: AppText.caption.copyWith(color: AppColors.inkMuted)),
              ),
            ]),
          ]),
        ),
        const SizedBox(width: AppSpacing.xs),
        const Icon(Icons.chevron_right_rounded, color: AppColors.inkMuted),
      ]),
    );
  }
}
