import 'package:flutter/material.dart';

import '../../../core/theme/app_accents.dart';
import '../../../core/theme/app_spacing.dart';
import '../../auth/data/auth_actions.dart';
import '../../shell/widgets/bf_app_drawer.dart';
import '../../../core/widgets/widgets.dart';
import '../../progress/data/progress_models.dart';
import '../../shell/task_router.dart';
import '../../shell/widgets/tab_header.dart';

/// Practice tab: header, hero, then the three trainers — AI Speaking as the purple highlight
/// card, Writing and the Pronunciation coach as feature cards.
class PracticeHubScreen extends StatelessWidget {
  const PracticeHubScreen({super.key, this.auth});

  /// Tests pass a fake; the app uses AuthService.instance (for the shared drawer/header).
  final AuthActions? auth;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: BfAppDrawer(auth: auth),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.only(
            bottom: AppSpacing.navClearance + MediaQuery.viewPaddingOf(context).bottom,
          ),
          children: [
            TabHeader(auth: auth),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const BfHeroTitle('Pick a skill\nto train today.'),
                const SizedBox(height: AppSpacing.section),
                BfEntrance(
                  index: 0,
                  child: BfHighlightCard(
                    leading: const BfIllustration(Illo.aiSpeaking, size: 72),
                    icon: Icons.record_voice_over_rounded,
                    overline: 'AI Speaking',
                    title: 'Talk your way to fluency',
                    subtitle: 'Talk with an AI partner about real-life situations.',
                    actionTooltip: 'Start AI Speaking',
                    onTap: () => openTask(context, TaskKind.speaking),
                  ),
                ),
                const SizedBox(height: AppSpacing.section),
                BfEntrance(
                  index: 1,
                  child: BfFeatureCard(
                    icon: Icons.edit_note_rounded,
                    accent: AppAccent.writing,
                    heading: 'Writing practice',
                    subtitle: 'Write on a topic and get instant, explained feedback.',
                    status: 'About 10 min',
                    actionTooltip: 'Start writing',
                    onTap: () => openTask(context, TaskKind.writing),
                  ),
                ),
                const SizedBox(height: AppSpacing.section),
                BfEntrance(
                  index: 2,
                  child: BfFeatureCard(
                    icon: Icons.graphic_eq_rounded,
                    accent: AppAccent.pronunciation,
                    heading: 'Pronunciation coach',
                    subtitle: 'Train the sounds you find hard, word by word.',
                    status: 'About 5 min',
                    actionTooltip: 'Open the pronunciation coach',
                    onTap: () => openTask(context, TaskKind.pronunciation),
                  ),
                ),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}
