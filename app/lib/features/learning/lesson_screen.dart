import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/speaker.dart';
import 'learning_models.dart';
import 'learning_repository.dart';

class LessonScreen extends StatefulWidget {
  const LessonScreen({super.key, required this.lessonId, required this.repository});

  final int lessonId;
  final LearningRepository repository;

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
    late final Future<LessonDetail> _future = widget.repository.lesson(widget.lessonId);
  bool _saving = false;

  Future<void> _complete() async {
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);     // keep it: we leave this screen
    try {
      final progress = await widget.repository.completeLesson(widget.lessonId);
      if (!mounted) return;
      Navigator.of(context).pop(true);
      messenger.showSnackBar(SnackBar(
        content: Text(progress.quizUnlocked
            ? 'All lessons done — level quiz unlocked! 🔓'
            : 'Lesson done (${progress.completedCount}/${progress.totalCount}).'),
      ));
    } on ApiException catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _speakButton(String text) => IconButton(
        icon: const Icon(Icons.volume_up),
        tooltip: 'Listen',
        onPressed: () => Speaker.instance.speak(text),
      );

  Widget _wordCard(BuildContext context, Map<String, dynamic> word) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(word['word'] as String,
                style: Theme.of(context).textTheme.headlineSmall)),
            _speakButton(word['word'] as String),
          ]),
          Text(word['meaning'] as String),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: Text('"${word['example']}"',
                style: const TextStyle(fontStyle: FontStyle.italic))),
            _speakButton(word['example'] as String),
          ]),
        ]),
      ),
    );
  }

  List<Widget> _grammar(BuildContext context, LessonDetail lesson) => [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(lesson.explanation, style: Theme.of(context).textTheme.bodyLarge),
          ),
        ),
        const SizedBox(height: 12),
        Text('Examples', style: Theme.of(context).textTheme.titleMedium),
        ...lesson.examples.map((example) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.check),
              title: Text(example),
              trailing: _speakButton(example),
            )),
      ];

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<LessonDetail>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        if (snapshot.hasError) {
          final error = snapshot.error;
          return Scaffold(
            appBar: AppBar(),
            body: Center(child: Text(error is ApiException ? error.message : 'Something went wrong.')),
          );
        }
        final lesson = snapshot.data!;
        return Scaffold(
          appBar: AppBar(title: Text(lesson.title)),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: lesson.isGrammar
                ? _grammar(context, lesson)
                : lesson.words.map((word) => _wordCard(context, word)).toList(),
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: FilledButton.icon(
                onPressed: lesson.completed || _saving ? null : _complete,
                icon: const Icon(Icons.check),
                label: Text(lesson.completed ? 'Completed ✓' : 'Mark as done'),
              ),
            ),
          ),
        );
      },
    );
  }
}