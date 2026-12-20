import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';

/// Help: a short FAQ (expandable) and a "Contact us" row with the support email (no sending).
class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  static const String supportEmail = 'support@bolofluent.app';

  static const faq = <(String, String)>[
    ('How do levels work?', 'Levels follow the CEFR scale, from A1 (beginner) to C1 (advanced). '
        'You move up a level after finishing its lessons and passing the level quiz.'),
    ('What is XP?', 'XP (experience points) are points you earn for lessons, quizzes, writing checks '
        'and challenges. They count towards your streak rewards, achievements and leaderboard rank.'),
    ('How is my writing checked?',
        'Your text is checked for grammar, spelling and clarity, with a score and the corrected '
            'version shown side by side so you can see exactly what changed.'),
    ('How does peer practice work and how do I report someone?',
        'You are matched with another learner for a short role-play chat. If something feels wrong, '
            'open the menu in the chat to report or block that person at any time.'),
    ('How do I change my daily goal?',
        'Open Profile & Settings and tap your daily goal to pick a new number of minutes.'),
    ('How do I delete my account?',
        'Open Profile & Settings, scroll to "Delete account" and type DELETE to confirm. '
            'This removes your account and everything in it.'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: bfAppBar(context, title: 'Help'),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screen),
        children: [
          const BfSectionHeader(overline: 'FAQ', title: 'Common questions'),
          const SizedBox(height: AppSpacing.sm),
          BfCard(
            padding: EdgeInsets.zero,
            child: Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: Column(children: [
                for (final (i, (question, answer)) in faq.indexed) ...[
                  if (i > 0) const Divider(height: 1, indent: AppSpacing.md, endIndent: AppSpacing.md),
                  ExpansionTile(
                    title: Text(question, style: AppText.label),
                    childrenPadding: const EdgeInsets.fromLTRB(AppSpacing.md, 0, AppSpacing.md, AppSpacing.md),
                    expandedCrossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(answer, style: AppText.bodySm.copyWith(color: AppColors.inkMuted)),
                    ],
                  ),
                ],
              ]),
            ),
          ),
          const SizedBox(height: AppSpacing.section),
          const BfSectionHeader(overline: 'STILL STUCK', title: 'Contact us'),
          const SizedBox(height: AppSpacing.sm),
          BfCard(
            child: Row(children: [
              const BfIconBubble(Icons.mail_outline_rounded),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Email our support team', style: AppText.label),
                  Text(supportEmail, style: AppText.bodySm.copyWith(color: AppColors.inkMuted)),
                ]),
              ),
            ]),
          ),
        ],
      ),
    );
  }
}
