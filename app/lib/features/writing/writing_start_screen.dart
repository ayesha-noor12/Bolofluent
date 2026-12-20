import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/navigation/bf_routes.dart';
import '../../core/theme/app_accents.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/widgets.dart';
import 'writing_editor_screen.dart';
import 'writing_history_screen.dart';
import 'writing_models.dart';
import 'writing_repository.dart';

/// Writing practice, step 1 (REAL backend): get a random topic for my level, or write my own.
/// Layout: hero, the random topic (feature card once there is one), and the own-topic field.
class WritingStartScreen extends StatefulWidget {
  const WritingStartScreen({super.key, this.repository});

  /// Tests can pass a fake repository.
  final WritingRepository? repository;

  @override
  State<WritingStartScreen> createState() => _WritingStartScreenState();
}

class _WritingStartScreenState extends State<WritingStartScreen> {
  late final WritingRepository _repository = widget.repository ?? writingRepository();
  final _topicController = TextEditingController();

  WritingTopic? _randomTopic;
  bool _loadingTopic = false;

  @override
  void dispose() {
    _topicController.dispose();
    super.dispose();
  }

  String get _ownTopic => _topicController.text.trim();

  Future<void> _getRandomTopic() async {
    setState(() => _loadingTopic = true);
    try {
      final topic = await _repository.randomTopic();
      if (mounted) setState(() => _randomTopic = topic);
    } on ApiException catch (error) {
      if (mounted) showBfSnackBar(context, error.message, onRetry: _getRandomTopic);
    } finally {
      if (mounted) setState(() => _loadingTopic = false);
    }
  }

  void _openEditor({required String topic, int? topicId}) =>
      BfRoutes.push(context, WritingEditorScreen(topic: topic, topicId: topicId));

  @override
  Widget build(BuildContext context) {
    final randomTopic = _randomTopic;
    return Scaffold(
      appBar: bfAppBar(context, title: 'Writing practice', actions: [
        BfRoundIconButton(
          icon: Icons.history_rounded,
          tooltip: 'My writing history',
          onPressed: () => BfRoutes.push(context, WritingHistoryScreen(repository: widget.repository)),
        ),
      ]),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.xxl),
        children: [
          const BfHeroTitle(
            'Write it.\nGet clear feedback.',
            subtitle: 'Grammar, spelling and style, each explained.',
          ),
          const SizedBox(height: AppSpacing.section),

          // ---- Option 1: a random topic for my level ----
          const BfSectionHeader(overline: 'OPTION 1', title: 'Get a topic'),
          const SizedBox(height: AppSpacing.xs),
          Text('We pick a topic that fits your writing level.', style: AppText.bodySm),
          const SizedBox(height: AppSpacing.sm),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            child: randomTopic == null
                ? const SizedBox.shrink()
                : Padding(
                    key: ValueKey(randomTopic.topicId),
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: BfFeatureCard(
                      icon: Icons.edit_note_rounded,
                      accent: AppAccent.writing,
                      heading: randomTopic.prompt,
                      subtitle: 'Your topic · ${randomTopic.level}',
                      status: 'Write about this',
                      actionIcon: Icons.edit_outlined,
                      actionTooltip: 'Write about this',
                      onTap: () => _openEditor(topic: randomTopic.prompt, topicId: randomTopic.topicId),
                    ),
                  ),
          ),
          BfPillButton(
            label: randomTopic == null ? 'Random topic' : 'Another topic',
            icon: Icons.shuffle_rounded,
            variant: BfPillVariant.outline,
            loading: _loadingTopic,
            onPressed: _getRandomTopic,
          ),
          const SizedBox(height: AppSpacing.lg),
          const BfOrDivider(),
          const SizedBox(height: AppSpacing.lg),

          // ---- Option 2: my own topic ----
          const BfSectionHeader(overline: 'OPTION 2', title: 'Your own topic'),
          const SizedBox(height: AppSpacing.sm),
          BfTextField(
            label: 'Your topic',
            controller: _topicController,
            hint: 'e.g. My best friend',
            maxLength: 300,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: AppSpacing.sm),
          BfPillButton(
            label: 'Start writing',
            icon: Icons.edit_outlined,
            onPressed: _ownTopic.isEmpty ? null : () => _openEditor(topic: _ownTopic),
          ),
        ],
      ),
    );
  }
}
