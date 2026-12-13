import 'package:flutter/material.dart';

import 'quiz_models.dart';

class QuizResultScreen extends StatelessWidget {
  const QuizResultScreen({super.key, required this.result});

  final QuizResult result;

  @override
  Widget build(BuildContext context) {
    final passed = result.passed;
    return Scaffold(
      appBar: AppBar(title: Text(passed ? 'Passed!' : 'Not passed yet')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Icon(passed ? Icons.emoji_events : Icons.refresh,
              size: 72, color: passed ? Colors.amber : Theme.of(context).colorScheme.primary),
          const SizedBox(height: 8),
          Text('${result.score}%',
              textAlign: TextAlign.center, style: Theme.of(context).textTheme.displaySmall),
          Text('${result.correctCount} of ${result.total} correct · pass mark ${result.passMark}%',
              textAlign: TextAlign.center),
          const SizedBox(height: 24),
          if (result.promoted)
            Card(
              child: ListTile(
                leading: const Icon(Icons.trending_up, color: Colors.green),
                title: Text('You moved up to Level ${result.newLevelNumber}! 🎉'),
                subtitle: Text('Band ${result.newCefrBand}'),
              ),
            ),
          if (result.checkpointUnlocked)
            const Card(
              child: ListTile(
                leading: Icon(Icons.flag),
                title: Text('Checkpoint test unlocked 🏁'),
                subtitle: Text('Pass it to move to the next CEFR band.'),
              ),
            ),
          if (result.courseCompleted)
            const Card(child: ListTile(leading: Icon(Icons.workspace_premium), title: Text('Course complete! 🏆'))),
          if (!passed) ...[
            const Text('Review these topics, then try again:'),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8,
                children: result.weakTopics.map((topic) => Chip(label: Text(topic))).toList()),
          ],
          const SizedBox(height: 24),
          FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Back to Learn')),
        ],
      ),
    );
  }
}