import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/navigation/bf_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_shadows.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../data/speaking_models.dart';
import '../data/speaking_repository.dart';
import 'speaking_feedback_screen.dart';

/// Conversation with the AI partner (demo): AI speaks → learner taps the mic (it morphs into stop,
/// waveform and timer run) → the transcript appears word by word → the AI answers.
/// After the scenario's turns: "Get my feedback".
class ConversationScreen extends StatefulWidget {
  const ConversationScreen({super.key, required this.scenario, required this.repository});

  final SpeakingScenario scenario;
  final SpeakingRepository repository;

  /// Demo microphone levels for the waveform.
  static const List<double> demoLevels = [0.2, 0.5, 0.8, 0.4, 0.9, 0.6, 0.3, 0.7, 0.5, 0.95, 0.4, 0.25, 0.6, 0.8, 0.35];

  @override
  State<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends State<ConversationScreen> {
  final List<ChatMessage> _messages = [];
  final List<String> _learnerTurns = [];
  final _scroll = ScrollController();
  RecordPhase _phase = RecordPhase.idle;
  bool _aiTyping = true;
  String? _partial;             // transcript being revealed
  int _shownWords = 0;
  Duration _elapsed = Duration.zero;
  Timer? _clock;
  Timer? _typing;
  String? _error;

  bool get _done => _learnerTurns.length >= widget.scenario.turns && !_aiTyping && _partial == null;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _clock?.cancel();
    _typing?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    try {
      final first = await widget.repository.opening(widget.scenario.id);
      if (!mounted) return;
      setState(() {
        _messages.add(ChatMessage(fromAi: true, text: first));
        _aiTyping = false;
        _error = null;
      });
    } catch (error) {
      if (mounted) setState(() => _error = friendlyError(error));
    }
  }

  void _toggleRecord() {
    if (_phase == RecordPhase.idle) {
      setState(() {
        _phase = RecordPhase.recording;
        _elapsed = Duration.zero;
      });
      _clock = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _elapsed += const Duration(seconds: 1));
      });
    } else if (_phase == RecordPhase.recording) {
      _clock?.cancel();
      _stopAndTranscribe();
    }
  }

  Future<void> _stopAndTranscribe() async {
    setState(() => _phase = RecordPhase.processing);
    final turn = _learnerTurns.length;
    try {
      final text = await widget.repository.transcribe(widget.scenario.id, turn);
      if (!mounted) return;
      await _reveal(text);
      _learnerTurns.add(text);
      setState(() {
        _messages.add(ChatMessage(fromAi: false, text: text));
        _partial = null;
        _phase = RecordPhase.idle;
        _aiTyping = true;
      });
      _scrollDown();
      final answer = await widget.repository.reply(widget.scenario.id, turn, text);
      if (!mounted) return;
      setState(() {
        if (answer != null) _messages.add(ChatMessage(fromAi: true, text: answer));
        _aiTyping = false;
      });
      _scrollDown();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _phase = RecordPhase.idle;
        _partial = null;
        _aiTyping = false;
      });
      showBfSnackBar(context, friendlyError(error));
    }
  }

  /// Shows the transcript word by word (instantly when motion is off).
  Future<void> _reveal(String text) {
    final words = text.split(' ');
    if (!BfMotion.of(context)) {
      setState(() {
        _partial = text;
        _shownWords = words.length;
      });
      return Future.value();
    }
    final done = Completer<void>();
    setState(() {
      _partial = text;
      _shownWords = 0;
    });
    _typing = Timer.periodic(AppMotion.typing, (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _shownWords++);
      if (_shownWords >= words.length) {
        timer.cancel();
        done.complete();
      }
    });
    return done.future;
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent, duration: AppMotion.base, curve: AppMotion.standard);
      }
    });
  }

  Future<void> _close() async {
    if (_learnerTurns.isEmpty) {
      Navigator.of(context).pop();
      return;
    }
    final leave = await showBfConfirm(context,
        title: 'End the conversation?', message: 'You will not get feedback for this talk.',
        confirmLabel: 'End', cancelLabel: 'Keep talking');
    if (leave && mounted) Navigator.of(context).pop();
  }

  void _feedback() => BfRoutes.fadeTo<void>(
        context,
        SpeakingFeedbackScreen(scenario: widget.scenario, learnerTurns: _learnerTurns, repository: widget.repository),
        replace: true,
      );

  @override
  Widget build(BuildContext context) {
    final partial = _partial;
    return PopScope(
      canPop: _learnerTurns.isEmpty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
        appBar: BfHeaderBar(
          leading: BfHeaderLeading.close,
          onLeading: _close,
          title: widget.scenario.title,
          actions: [
            BfStatusPill(
                'Turn ${(_learnerTurns.length + 1).clamp(1, widget.scenario.turns)} of ${widget.scenario.turns}'),
          ],
        ),
        body: Column(children: [
          Expanded(
            child: _error != null
                ? BfErrorState(message: _error!, onRetry: _start)
                : ListView(
                    controller: _scroll,
                    padding: const EdgeInsets.all(AppSpacing.screen),
                    children: [
                      for (final m in _messages) BfEntrance(child: BfChatBubble(text: m.text, mine: !m.fromAi)),
                      if (partial != null)
                        BfChatBubble(text: partial.split(' ').take(_shownWords).join(' '), mine: true),
                      if (_aiTyping) const Align(alignment: Alignment.centerLeft, child: BfTypingDots()),
                    ],
                  ),
          ),
          _Dock(
            phase: _phase,
            elapsed: _elapsed,
            done: _done,
            canRecord: !_aiTyping && _partial == null && _error == null,
            onRecord: _toggleRecord,
            onFeedback: _feedback,
          ),
        ]),
      ),
    );
  }
}

class _Dock extends StatelessWidget {
  const _Dock({
    required this.phase,
    required this.elapsed,
    required this.done,
    required this.canRecord,
    required this.onRecord,
    required this.onFeedback,
  });

  final RecordPhase phase;
  final Duration elapsed;
  final bool done;
  final bool canRecord;
  final VoidCallback onRecord;
  final VoidCallback onFeedback;

  @override
  Widget build(BuildContext context) {
    final recording = phase == RecordPhase.recording;
    return Container(
      padding: EdgeInsets.fromLTRB(AppSpacing.screen, AppSpacing.md, AppSpacing.screen,
          AppSpacing.md + MediaQuery.viewPaddingOf(context).bottom),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
        boxShadow: AppShadows.soft,
      ),
      child: done
          ? Column(mainAxisSize: MainAxisSize.min, children: [
              Text('Great talk! Ready for your scores?', style: AppText.label),
              const SizedBox(height: AppSpacing.sm),
              BfPillButton(label: 'Get my feedback', icon: Icons.insights_rounded, onPressed: onFeedback),
            ])
          : Column(mainAxisSize: MainAxisSize.min, children: [
              AnimatedOpacity(
                duration: AppMotion.fast,
                opacity: recording ? 1 : 0.6,
                child: BfWaveform(levels: ConversationScreen.demoLevels, live: recording, height: 40),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                switch (phase) {
                  RecordPhase.recording => 'Listening… ${formatClock(elapsed)}  ·  tap to stop',
                  RecordPhase.processing => 'Turning your voice into text…',
                  RecordPhase.idle => canRecord ? 'Tap the mic and answer' : 'Wait for your partner…',
                },
                style: AppText.caption.copyWith(color: recording ? AppColors.error : AppColors.inkMuted),
              ),
              const SizedBox(height: AppSpacing.xs),
              BfRecordButton(phase: phase, onTap: canRecord || recording ? onRecord : null),
            ]),
    );
  }
}
