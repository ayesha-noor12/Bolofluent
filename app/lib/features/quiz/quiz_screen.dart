import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/api_client.dart';
import '../../core/screen_protection.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/widgets.dart';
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
      final go = await showBfConfirm(
        context,
        title: 'Submit now?',
        message: 'You have $unanswered unanswered question(s). They will count as wrong.',
        confirmLabel: 'Submit',
        cancelLabel: 'Keep answering',
        icon: Icons.send_outlined,
      );
      if (!go) return;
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
    final leave = await showBfConfirm(
      context,
      title: 'Leave the quiz?',
      message: 'This will count as a failed attempt.',
      confirmLabel: 'Leave',
      cancelLabel: 'Stay',
      icon: Icons.logout_rounded,
    );
    if (leave) {
      await _end('You left the quiz.', terminateReason: 'user_quit');
      if (mounted) Navigator.of(context).pop();          // returns null → no result page
    }
  }

  // ---------- UI (restyled; the rules above are unchanged) ----------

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
    if (_error != null) return _message(context, Icons.lock_rounded, _error!);
    if (_endedMessage != null) return _message(context, Icons.block_rounded, _endedMessage!);
    final quiz = _quiz;
    if (quiz == null) return const BfLoading(message: 'Preparing your quiz…');

    final question = quiz.questions[_index];
    final isLast = _index == quiz.questions.length - 1;
    final long = question.options.any((o) => o.length > 22);
    final image = question.imageKey;
    return Stack(children: [
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // Header: round close, "Question 1 of 5", timer pill.
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.md, AppSpacing.screen, 0),
          child: Row(children: [
            BfRoundIconButton(icon: Icons.close_rounded, tooltip: 'Leave the quiz', onPressed: _confirmQuit),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text('Question ${_index + 1} of ${quiz.questions.length}',
                  maxLines: 2, style: AppText.labelSm.copyWith(color: AppColors.inkMuted)),
            ),
            const SizedBox(width: AppSpacing.xs),
            BfTimerPill(remaining: _timeLeft),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.md, AppSpacing.screen, 0),
          child: BfProgressBar(value: (_index + 1) / quiz.questions.length),
        ),
        Expanded(
          child: LayoutBuilder(builder: (context, box) {
            final imageSize = ((box.maxWidth - AppSpacing.screen * 2) * 0.6).clamp(120.0, 240.0);
            return ListView(
              key: ValueKey(_index),
              padding: const EdgeInsets.all(AppSpacing.screen),
              children: [
                Text(question.prompt, textAlign: TextAlign.center, style: AppText.h1.copyWith(height: 1.2)),
                if (image != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  Center(child: BfIllustration.object(image, size: imageSize)),
                ],
                const SizedBox(height: AppSpacing.md),
                Text('Pick the best answer', textAlign: TextAlign.center, style: AppText.body),
                const SizedBox(height: AppSpacing.lg),
                BfOptionGrid(forceColumn: long, children: [
                  for (var i = 0; i < question.options.length; i++)
                    BfOptionPill(
                      label: question.options[i],
                      alignStart: long,
                      state: _answers[question.questionId] == i ? BfOptionState.selected : BfOptionState.idle,
                      onTap: () => setState(() => _answers[question.questionId] = i),
                    ),
                ]),
              ],
            );
          }),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.lg),
          child: Row(children: [
            if (_index > 0) ...[
              BfRoundIconButton(
                icon: Icons.arrow_back_rounded,
                tooltip: 'Previous question',
                size: 60,
                onPressed: () => setState(() => _index--),
              ),
              const SizedBox(width: AppSpacing.sm),
            ],
            Expanded(
              child: isLast
                  ? BfPillButton(label: 'Submit', loading: _submitting, onPressed: _submitting ? null : _submit)
                  : BfPillButton(
                      label: 'Next',
                      trailingIcon: Icons.arrow_forward_rounded,
                      onPressed: () => setState(() => _index++),
                    ),
            ),
          ]),
        ),
      ]),
      if (_warning) _warningOverlay(context),
    ]);
  }

  Widget _warningOverlay(BuildContext context) => Positioned.fill(
        child: Container(
          color: AppColors.scrim,
          alignment: Alignment.center,
          padding: const EdgeInsets.all(AppSpacing.screen),
          child: BfCard(
            radius: AppRadius.xl,
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const BfIconBubble(Icons.warning_amber_rounded, size: 64, color: AppColors.warningBg, iconColor: AppColors.warning),
              const SizedBox(height: AppSpacing.md),
              Text('Come back to the quiz!', style: AppText.h2, textAlign: TextAlign.center),
              const SizedBox(height: AppSpacing.xxs),
              Text('It ends in 5 seconds if you leave.', style: AppText.body, textAlign: TextAlign.center),
            ]),
          ),
        ),
      );

  Widget _message(BuildContext context, IconData icon, String text) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const BfImageMascot(mood: MascotMood.sad, size: 130),
            const SizedBox(height: AppSpacing.lg),
            BfStatusPill('Quiz ended', icon: icon, color: AppColors.errorBg, textColor: AppColors.error),
            const SizedBox(height: AppSpacing.md),
            Text(text, textAlign: TextAlign.center, style: AppText.h2),
            const SizedBox(height: AppSpacing.xl),
            BfPillButton(label: 'Back to my journey', onPressed: () => Navigator.of(context).pop()),
          ]),
        ),
      );
}
