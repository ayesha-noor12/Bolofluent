import 'package:flutter/material.dart';

import '../../../core/constants/cefr.dart';
import '../../../core/navigation/bf_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_shadows.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../../quiz/quiz_flow.dart';
import '../learning_models.dart';
import '../learning_repository.dart';
import 'lesson_player_screen.dart';

/// Level overview (REAL data): hero with the level, the lessons as a roadmap, and the level quiz.
/// The round badge at the top flies in from the map stop (Hero).
class LevelOverviewScreen extends StatefulWidget {
  const LevelOverviewScreen({super.key, this.repository, this.heroTag});

  final LearningRepository? repository;
  final String? heroTag;

  @override
  State<LevelOverviewScreen> createState() => _LevelOverviewScreenState();
}

class _LevelOverviewScreenState extends State<LevelOverviewScreen> {
  late final LearningRepository _repository = widget.repository ?? learningRepository();
  late Future<CurrentLevel> _future = _repository.currentLevel();

  void _reload() {
    if (!mounted) return;
    final next = _repository.currentLevel();
    setState(() {
      _future = next;
    });
  }

  Future<void> _openLesson(LessonSummary lesson) async {
    await BfRoutes.pushFullScreen<bool>(
        context, LessonPlayerScreen(lessonId: lesson.lessonId, repository: _repository));
    _reload();
  }

  Future<void> _startQuiz() async {
    await runQuizFlow(context);
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: bfAppBar(context, title: 'Level overview'),
      body: FutureBuilder<CurrentLevel>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done && !snapshot.hasData) return const BfSkeletonList();
          if (snapshot.hasError) return BfErrorState(message: friendlyError(snapshot.error), onRetry: _reload);
          final level = snapshot.data!;
          final current = level.lessons.indexWhere((l) => !l.completed);
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.xxl),
              children: [
                _Header(level: level, heroTag: widget.heroTag),
                const SizedBox(height: AppSpacing.section),
                Text('LESSONS', style: AppText.overline),
                const SizedBox(height: AppSpacing.sm),
                if (level.lessons.isEmpty)
                  const BfToneBanner(tone: BfTone.info, title: 'No lessons in this level yet')
                else
                  BfEntrance(
                    child: BfTimeline(items: [
                      for (final (i, lesson) in level.lessons.indexed)
                        BfTimelineItem(
                          title: lesson.title,
                          subtitle: '${lesson.isGrammar ? 'Grammar' : 'Vocabulary'} · lesson ${lesson.position}',
                          icon: lesson.isGrammar ? Icons.rule_rounded : Icons.menu_book_outlined,
                          done: lesson.completed,
                          current: i == current,
                          trailing: lesson.completed
                              ? Text('Done', style: AppText.labelSm.copyWith(color: AppColors.success))
                              : const Icon(Icons.play_arrow_rounded, color: AppColors.primary),
                          onTap: () => _openLesson(lesson),
                        ),
                    ]),
                  ),
                const SizedBox(height: AppSpacing.section),
                _QuizCard(level: level, onStart: _startQuiz),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.level, this.heroTag});

  final CurrentLevel level;
  final String? heroTag;

  @override
  Widget build(BuildContext context) {
    final progress = level.totalCount == 0 ? 0.0 : level.completedCount / level.totalCount;
    final badge = Container(
      width: 76,
      height: 76,
      decoration: BoxDecoration(
        color: AppColors.surface,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.primary, width: 4),
        boxShadow: AppShadows.soft,
      ),
      alignment: Alignment.center,
      child: Text('${level.levelNumber}', style: AppText.h1.copyWith(color: AppColors.primary)),
    );
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        heroTag == null ? badge : Hero(tag: heroTag!, child: Material(type: MaterialType.transparency, child: badge)),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(spacing: AppSpacing.xs, runSpacing: AppSpacing.xxs, crossAxisAlignment: WrapCrossAlignment.center, children: [
              BfLevelBadge(level.cefrBand),
              Text('Stop ${level.bandPosition} of ${level.levelsInBand}', style: AppText.caption),
            ]),
            const SizedBox(height: AppSpacing.xxs),
            Text('Level ${level.levelNumber}', style: AppText.hero),
          ]),
        ),
      ]),
      const SizedBox(height: AppSpacing.sm),
      Text(level.levelTitle, style: AppText.h2),
      const SizedBox(height: AppSpacing.xxs),
      Text(cefrMeaning(level.cefrBand), style: AppText.body),
      const SizedBox(height: AppSpacing.md),
      BfProgressBar(value: progress, semanticLabel: '${level.completedCount} of ${level.totalCount} lessons done'),
      const SizedBox(height: AppSpacing.xs),
      BfStatusPill('${level.completedCount} of ${level.totalCount} lessons done'),
    ]);
  }
}

class _QuizCard extends StatelessWidget {
  const _QuizCard({required this.level, required this.onStart});

  final CurrentLevel level;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final checkpoint = level.checkpointNext ? ' After this quiz: the ${level.cefrBand} checkpoint test.' : '';
    if (level.quizUnlocked) {
      return BfHighlightCard(
        overline: 'Level quiz',
        title: 'Start level quiz',
        subtitle: 'Timed, full screen and calm. Leaving the app ends the quiz.$checkpoint',
        actionTooltip: 'Start level quiz',
        onTap: onStart,
      );
    }
    return BfCard(
      radius: 32,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const BfIconBubble(Icons.lock_outline_rounded),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text('Level quiz', style: AppText.h2)),
        ]),
        const SizedBox(height: AppSpacing.xs),
        Text('Finish every lesson above to unlock it.$checkpoint', style: AppText.bodySm),
        const SizedBox(height: AppSpacing.md),
        const BfPillButton(
          label: 'Finish all lessons to unlock the quiz',
          icon: Icons.lock_outline_rounded,
          variant: BfPillVariant.outline,
          onPressed: null,
        ),
      ]),
    );
  }
}
