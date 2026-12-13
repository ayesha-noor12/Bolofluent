import 'package:flutter/material.dart';

import 'writing_editor_screen.dart';

class WritingStartScreen extends StatefulWidget {
  const WritingStartScreen({super.key});

  @override
  State<WritingStartScreen> createState() => _WritingStartScreenState();
}

class _WritingStartScreenState extends State<WritingStartScreen> {
  final _topicController = TextEditingController();

  @override
  void dispose() {
    _topicController.dispose();
    super.dispose();
  }

  String get _topic => _topicController.text.trim();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Writing practice')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Choose a topic', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          const Text('Write about your own topic. Random topics for your level '
              'will work once the database is connected.'),
          const SizedBox(height: 16),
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
            onPressed: _topic.isEmpty
                ? null
                : () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => WritingEditorScreen(topic: _topic),
                    )),
            icon: const Icon(Icons.edit),
            label: const Text('Start writing'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: null,          // needs GET /writing/topics/random (database)
            icon: const Icon(Icons.shuffle),
            label: const Text('Random topic (coming soon)'),
          ),
        ],
      ),
    );
  }
}