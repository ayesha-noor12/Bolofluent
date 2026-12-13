import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/api_client.dart';
import '../../core/screen_protection.dart';
import 'quiz_models.dart';
import 'quiz_repository.dart';

/// Full-screen level quiz with anti-cheat (SRDS 3.1.4, UC-03, Table 5.2, Fig 5.13).
/// When submitted, it closes itself and RETURNS the QuizResult to the screen that opened it.
class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key, this.quizType = 'level_end', this.repository});

  final String quizType;
  final QuizRepository? repository;

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> with WidgetsBindingObserver {
  late final QuizRepository _repository = widget.repository ?? quizRepository();

  QuizStart? _quiz;
  String? _error;              // could not start
  String? _endedMessage;       // quiz ended early (left app, time up, ...)
  bool _submitting = false;
  bool _warning = false;       // "Warned" state of Fig 5.13 (5-second grace)
  int _index = 0;
  final Map<int, int> _answers = {};
  Duration _timeLeft = Duration.zero;

  Timer? _heartbeatTimer;
  Timer? _countdownTimer;
  Timer? _warningTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);   // listen to app lifecycle (SRDS 3.3.3)
    _start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopGuards();
    super.dispose();
  }

  // ---------- Start ----------

  Future<void> _start() async {
    try {
      final quiz = await _repository.start(widget.quizType);
      if (!mounted) return;
      setState(() {
        _quiz = quiz;
        _timeLeft = quiz.deadline.difference(DateTime.now());
      });
      await ScreenProtection.enable();                                   // no screenshots
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky); // full screen
      _heartbeatTimer = Timer.periodic(
          Duration(seconds: quiz.heartbeatIntervalSec), (_) => _sendHeartbeat());
      _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  // ---------- Guards: timer, heartbeat, lifecycle ----------

  void _tick() {
    final quiz = _quiz;
    if (quiz == null || _endedMessage != null) return;
    final left = quiz.deadline.difference(DateTime.now());
    if (left <= Duration.zero) {
      _end('Time is up for this quiz.');                                 // UC-03 A2
    } else {
      setState(() => _timeLeft = left);
    }
  }

  Future<void> _sendHeartbeat() async {
    final quiz = _quiz;
    if (quiz == null || _endedMessage != null) return;
    try {
      await _repository.heartbeat(quiz.attemptId);
    } on ApiException catch (error) {
      _end(error.message);                                               // server says: ended
    }
  }

  void _stopGuards() {
    _heartbeatTimer?.cancel();
    _countdownTimer?.cancel();
    _warningTimer?.cancel();
    ScreenProtection.disable();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  Future<void> _end(String message, {String? terminateReason}) async {
    if (_endedMessage != null) return;                                   // end only once
    _stopGuards();
    if (mounted) {
      setState(() {
        _endedMessage = message;
        _warning = false;
      });
    }
    final quiz = _quiz;
    if (terminateReason != null && quiz != null) {
      try {
        await _repository.terminate(quiz.attemptId, terminateReason);    // tell the server
      } on ApiException {
        // The server will also end it by itself (no heartbeat for 45 s)
      }
    }
  }

  /// SRDS Table 5.2 / Algorithm 5.6.2 — runs whenever the app changes state.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_quiz == null || _endedMessage != null || _submitting) return;
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        // R1: app switched, minimised or closed → end immediately
        _warningTimer?.cancel();
        _end('The quiz ended because you left the app.', terminateReason: 'app_left');
      case AppLifecycleState.inactive:
        // R2/R3: short interruption → warn, end if not back within 5 seconds
        setState(() => _warning = true);
        _warningTimer?.cancel();
        _warningTimer = Timer(const Duration(seconds: 5), () => _end(
            'The quiz ended because you did not come back within 5 seconds.',
            terminateReason: 'inactive_timeout'));
      case AppLifecycleState.resumed:
        _warningTimer?.cancel();
        if (mounted) setState(() => _warning = false);
    }
  }

  // ---------- Submit / quit ----------

  Future<void> _submit() async {
    final quiz = _quiz!;
    final unanswered = quiz.questions.length - _answers.length;
    if (unanswered > 0) {
      final go = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Submit now?'),
          content: Text('You have $unanswered unanswered question(s). They will count as wrong.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Keep answering')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Submit')),
          ],
        ),
      );
      if (go != true) return;
    }
    setState(() => _submitting = true);
    try {
      final result = await _repository.submit(quiz.attemptId, _answers);   // graded on the "server"
      _stopGuards();
      if (!mounted) return;
      Navigator.of(context).pop(result);      // give the result back to the Learn screen
    } on ApiException catch (error) {
      _end(error.message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _confirmQuit() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Leave the quiz?'),
        content: const Text('This will count as a failed attempt.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Stay')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Leave')),
        ],
      ),
    );
    if (leave == true) {
      await _end('You left the quiz.', terminateReason: 'user_quit');
      if (mounted) Navigator.of(context).pop();          // returns null → no result page
    }
  }

  // ---------- UI ----------

  String _format(Duration d) =>
      '${d.inMinutes.toString().padLeft(2, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final running = _quiz != null && _endedMessage == null && _error == null;
    return PopScope(
      canPop: !running,                                     // during the quiz → ask first
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmQuit();
      },
      child: Scaffold(body: SafeArea(child: _body(context))),
    );
  }

  Widget _body(BuildContext context) {
    if (_error != null) return _message(context, Icons.lock, _error!);
    if (_endedMessage != null) return _message(context, Icons.block, _endedMessage!);
    final quiz = _quiz;
    if (quiz == null) return const Center(child: CircularProgressIndicator());

    final question = quiz.questions[_index];
    final isLast = _index == quiz.questions.length - 1;
    return Stack(children: [
      Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Text('Question ${_index + 1} of ${quiz.questions.length}'),
            const Spacer(),
            const Icon(Icons.timer_outlined, size: 18),
            const SizedBox(width: 4),
            Text(_format(_timeLeft),
                style: TextStyle(color: _timeLeft.inSeconds < 60 ? Colors.red : null,
                    fontWeight: FontWeight.bold)),
          ]),
          const SizedBox(height: 8),
          LinearProgressIndicator(value: (_index + 1) / quiz.questions.length),
          const SizedBox(height: 24),
          Text(question.prompt, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 16),
          for (var i = 0; i < question.options.length; i++)
            Card(
              child: ListTile(
                leading: Icon(_answers[question.questionId] == i
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked),
                title: Text(question.options[i]),
                selected: _answers[question.questionId] == i,
                onTap: () => setState(() => _answers[question.questionId] = i),
              ),
            ),
          const Spacer(),
          Row(children: [
            OutlinedButton(
              onPressed: _index > 0 ? () => setState(() => _index--) : null,
              child: const Text('Back'),
            ),
            const Spacer(),
            isLast
                ? FilledButton(
                    onPressed: _submitting ? null : _submit,
                    child: Text(_submitting ? 'Submitting…' : 'Submit'),
                  )
                : FilledButton(
                    onPressed: () => setState(() => _index++),
                    child: const Text('Next'),
                  ),
          ]),
        ]),
      ),
      if (_warning) _warningOverlay(context),
    ]);
  }

  Widget _warningOverlay(BuildContext context) => Positioned.fill(
        child: Container(
          color: Colors.black54,
          alignment: Alignment.center,
          child: const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.warning_amber, size: 48, color: Colors.amber),
                SizedBox(height: 8),
                Text('Come back to the quiz!', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                Text('It ends in 5 seconds if you leave.'),
              ]),
            ),
          ),
        ),
      );

  Widget _message(BuildContext context, IconData icon, String text) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text(text, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 24),
            FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Back to lessons')),
          ]),
        ),
      );
}