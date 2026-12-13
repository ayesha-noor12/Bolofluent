import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import 'writing_models.dart';
import 'writing_repository.dart';
import 'writing_result_screen.dart';

// Same limits as the backend config (the backend still checks again — never trust only the app).
const int minWords = 30;
const int maxWords = 300;
final RegExp _wordPattern = RegExp(r"[A-Za-z0-9']+");   // same rule as backend count_words

int countWords(String text) => _wordPattern.allMatches(text).length;

class WritingEditorScreen extends StatefulWidget {
  const WritingEditorScreen({super.key, required this.topic, this.topicId, this.checkText});

  final String topic;

  /// Set when the topic came from "Random topic"; null = the learner typed their own.
  final int? topicId;

  /// Tests pass a fake checker; the real app saves through the repository.
  final Future<WritingResult> Function(String text)? checkText;

  @override
  State<WritingEditorScreen> createState() => _WritingEditorScreenState();
}

class _WritingEditorScreenState extends State<WritingEditorScreen> {
  final _controller = TextEditingController();
  bool _checking = false;

  int get _words => countWords(_controller.text);
  bool get _canSubmit => !_checking && _words >= minWords && _words <= maxWords;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Real app: POST /writing/submissions with the topic (saved to history).
  Future<WritingResult> _saveAndCheck(String text) => WritingRepository().submit(
        text: text,
        topicId: widget.topicId,
        topicText: widget.topicId == null ? widget.topic : null,
      );

  Future<void> _submit() async {
    setState(() => _checking = true);
    final check = widget.checkText ?? _saveAndCheck;
    try {
      final result = await check(_controller.text);
      if (!mounted) return;
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => WritingResultScreen(
            topic: widget.topic, text: _controller.text, result: result),
      ));
    } on ApiException catch (error) {
      if (!mounted) return;
      // SRDS 3.3.1: problems shown at the bottom with a Retry button
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(error.message),
        action: SnackBarAction(label: 'Retry', onPressed: _submit),
      ));
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  String get _counterText {
    if (_words < minWords) return '$_words words · write at least $minWords';
    if (_words > maxWords) return '$_words words · maximum is $maxWords';
    return '$_words words ✓';
  }

  Color _counterColor(BuildContext context) {
    if (_words > maxWords) return Colors.red;
    if (_words >= minWords) return Colors.green;
    return Theme.of(context).colorScheme.onSurfaceVariant;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Write')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text('Topic: ${widget.topic}',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: TextField(
                  controller: _controller,
                  maxLines: null,
                  expands: true,
                  textAlignVertical: TextAlignVertical.top,
                  keyboardType: TextInputType.multiline,
                  decoration: const InputDecoration(
                    hintText: 'Start writing here…',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (_) => setState(() {}),     // redraw → counter updates live
                ),
              ),
              const SizedBox(height: 8),
              Text(_counterText, style: TextStyle(color: _counterColor(context))),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: _canSubmit ? _submit : null,
                icon: _checking
                    ? const SizedBox(
                        width: 16, height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.check),
                label: Text(_checking ? 'Checking your writing…' : 'Check my writing'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}