import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import 'writing_editor_screen.dart';
import 'writing_history_screen.dart';
import 'writing_models.dart';
import 'writing_repository.dart';

class WritingStartScreen extends StatefulWidget {
  const WritingStartScreen({super.key, this.repository});

  /// Tests can pass a fake repository.
  final WritingRepository? repository;

  @override
  State<WritingStartScreen> createState() => _WritingStartScreenState();
}

class _WritingStartScreenState extends State<WritingStartScreen> {
  late final WritingRepository _repository = widget.repository ?? WritingRepository();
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
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) setState(() => _loadingTopic = false);
    }
  }

  void _openEditor({required String topic, int? topicId}) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => WritingEditorScreen(topic: topic, topicId: topicId),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final randomTopic = _randomTopic;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Writing practice'),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: 'My writing history',
            onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const WritingHistoryScreen())),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ---- Option 1: a random topic for your level ----
          Text('Get a topic', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          const Text('We pick a topic that fits your writing level.'),
          const SizedBox(height: 12),
          if (randomTopic != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    const Icon(Icons.lightbulb_outline),
                    const SizedBox(width: 8),
                    Chip(label: Text('Level ${randomTopic.level}')),
                  ]),
                  const SizedBox(height: 8),
                  Text(randomTopic.prompt, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () =>
                        _openEditor(topic: randomTopic.prompt, topicId: randomTopic.topicId),
                    icon: const Icon(Icons.edit),
                    label: const Text('Write about this'),
                  ),
                ]),
              ),
            ),
          OutlinedButton.icon(
            onPressed: _loadingTopic ? null : _getRandomTopic,
            icon: _loadingTopic
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.shuffle),
            label: Text(randomTopic == null ? 'Random topic' : 'Another topic'),
          ),

          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Row(children: [
              Expanded(child: Divider()),
              Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Text('or')),
              Expanded(child: Divider()),
            ]),
          ),

          // ---- Option 2: your own topic ----
          Text('Your own topic', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          TextField(
            controller: _topicController,
            maxLength: 300,
            decoration: const InputDecoration(
              labelText: 'Your topic',
              hintText: 'e.g. My best friend',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _ownTopic.isEmpty ? null : () => _openEditor(topic: _ownTopic),
            icon: const Icon(Icons.edit),
            label: const Text('Start writing'),
          ),
        ],
      ),
    );
  }
}