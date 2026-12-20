import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../../shell/task_router.dart';
import '../data/progress_models.dart';
import '../data/progress_repository.dart';

/// Weak points found across lessons, writing and speaking — each with an example and a fix.
class WeaknessesScreen extends StatefulWidget {
  const WeaknessesScreen({super.key, this.repository});

  final ProgressRepository? repository;

  @override
  State<WeaknessesScreen> createState() => _WeaknessesScreenState();
}

class _WeaknessesScreenState extends State<WeaknessesScreen> {
  late final ProgressRepository _repository = widget.repository ?? progressRepository();
  late Future<List<Weakness>> _future = _repository.weaknesses();

  void _reload() {
    final next = _repository.weaknesses();
    setState(() {
      _future = next;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: bfAppBar(context, title: 'Weak points'),
      body: BfFutureView<List<Weakness>>(
        future: _future,
        onRetry: _reload,
        isEmpty: (w) => w.isEmpty,
        emptyTitle: 'No weak points found',
        emptyMessage: 'Keep practising. We will show patterns in your mistakes here.',
        builder: (context, items) => ListView(
          padding: const EdgeInsets.all(AppSpacing.screen),
          children: [
            Text('Found in the last 2 weeks, most frequent first.', style: AppText.body.copyWith(color: AppColors.inkMuted)),
            const SizedBox(height: AppSpacing.md),
            for (final (i, w) in items.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: BfEntrance(
                  index: i,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    BfTipCard(
                      title: w.topic,
                      icon: w.skill.icon,
                      said: w.wrong,
                      better: w.right,
                      why: '${w.tip}  ·  Seen ${w.count} times',
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () => openTask(context, taskForSkill(w.skill)),
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: const Text('Practise this'),
                      ),
                    ),
                  ]),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
