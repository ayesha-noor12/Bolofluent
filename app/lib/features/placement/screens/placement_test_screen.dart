import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/data/auth_actions.dart';
import '../data/placement_models.dart';
import '../data/placement_repository.dart';
import '../data/placement_scoring.dart';
import '../widgets/leave_test_sheet.dart';
import '../widgets/record_panel.dart';
import '../widgets/section_intro.dart';
import '../widgets/test_steps.dart';
import 'placement_result_screen.dart';

enum _Kind { intro, choice, writing, speaking }

/// One screenful of the test: a section intro or one task.
class _Step {
  const _Step(this.kind, this.section, {this.question, this.sentence, this.number = 0, this.total = 0});
  final _Kind kind;
  final PlacementSection section;
  final ChoiceQuestion? question;
  final SpeakingSentence? sentence;
  final int number;     // 3 in "3 / 8"
  final int total;      // 8 in "3 / 8"
}

/// The placement test (light, calm; no anti-cheat by design): four parts, one task per screen.
class PlacementTestScreen extends StatefulWidget {
  const PlacementTestScreen({super.key, this.auth, this.repository});

  final AuthActions? auth;
  final PlacementRepository? repository;

  @override
  State<PlacementTestScreen> createState() => _PlacementTestScreenState();
}

class _PlacementTestScreenState extends State<PlacementTestScreen> {
  late final PlacementRepository _repo = widget.repository ?? placementRepository();
  final _answers = PlacementAnswers();
  final _writing = TextEditingController();
  PlacementTest? _test;
  List<_Step> _steps = const [];
  Object? _loadError;
  int _index = 0;
  RecordState _record = RecordState.idle;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    _writing.addListener(() => setState(() => _answers.writing = _writing.text));
    _load();
  }

  @override
  void dispose() {
    _writing.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loadError = null);
    try {
      final test = await _repo.loadTest();
      if (!mounted) return;
      setState(() {
        _test = test;
        _steps = _buildSteps(test);
      });
    } catch (error) {
      if (mounted) setState(() => _loadError = error);
    }
  }

  static List<_Step> _buildSteps(PlacementTest test) {
    final steps = <_Step>[];
    void part(PlacementSection section, int count, _Step Function(int i) task) {
      steps.add(_Step(_Kind.intro, section, total: count));
      for (var i = 0; i < count; i++) {
        steps.add(task(i));
      }
    }

    for (final (section, questions) in [
      (PlacementSection.vocabulary, test.vocabulary),
      (PlacementSection.grammar, test.grammar),
    ]) {
      part(section, questions.length, (i) => _Step(_Kind.choice, section,
          question: questions[i], number: i + 1, total: questions.length));
    }
    part(PlacementSection.writing, 1,
        (_) => const _Step(_Kind.writing, PlacementSection.writing, number: 1, total: 1));
    part(PlacementSection.speaking, test.speaking.length, (i) => _Step(_Kind.speaking,
        PlacementSection.speaking, sentence: test.speaking[i], number: i + 1, total: test.speaking.length));
    return steps;
  }

  _Step get _step => _steps[_index];

  /// Tasks finished before the current screen (section intros don't count).
  double get _progress {
    if (_checking) return 1;
    final done = _steps.take(_index).where((step) => step.kind != _Kind.intro).length;
    return done / _test!.questionCount;
  }

  bool get _canContinue => switch (_step.kind) {
        _Kind.intro => true,
        _Kind.choice => _answers.choices.containsKey(_step.question!.id),
        _Kind.writing => PlacementScoring.countWords(_writing.text) >= _test!.writing.minWords,
        _Kind.speaking => _record == RecordState.done,
      };

  void _next() {
    FocusScope.of(context).unfocus();
    if (_index == _steps.length - 1) {
      _finish();
    } else {
      setState(() {
        _index++;
        _record = RecordState.idle;
      });
    }
  }

  void _onRecordTap() {
    final id = _step.sentence!.id;
    setState(() {
      _record = _record == RecordState.recording ? RecordState.done : RecordState.recording;
      if (_record == RecordState.done) {
        _answers.spoken.add(id);
      } else {
        _answers.spoken.remove(id);                    // recording again replaces the old one
      }
    });
  }

  Future<void> _finish() async {
    setState(() => _checking = true);
    try {
      final result = await _repo.submit(_test!, _answers);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(
          builder: (_) => PlacementResultScreen(result: result, auth: widget.auth)));
    } catch (_) {
      if (!mounted) return;
      setState(() => _checking = false);
      showBfSnackBar(context, 'Could not check your answers. Please try again.', onRetry: _finish);
    }
  }

  Future<void> _confirmLeave() async {
    if (_checking) return;
    final leave = await showLeaveTestSheet(context);
    if (leave && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,                                      // Back asks first, like the close button
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: Scaffold(appBar: _appBar(), body: _body()),
    );
  }

  PreferredSizeWidget _appBar() {
    final ready = _test != null && !_checking;
    return BfHeaderBar(
      leading: _checking ? BfHeaderLeading.none : BfHeaderLeading.close,
      onLeading: _confirmLeave,
      title: ready ? _step.section.label : null,
      actions: [
        if (ready && _step.kind != _Kind.intro) BfStatusPill('${_step.number} / ${_step.total}'),
      ],
    );
  }

  Widget _body() {
    if (_loadError != null) {
      return BfErrorState(message: 'Could not load the test.', onRetry: _load);
    }
    if (_test == null) return const BfLoading(message: 'Preparing your test…');
    if (_checking) return const _Checking();

    final last = _index == _steps.length - 1;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
        child: BfProgressBar(value: _progress, semanticLabel: 'Test progress'),
      ),
      Expanded(
        child: AnimatedSwitcher(
          duration: AppMotion.base,
          switchInCurve: AppMotion.standard,
          switchOutCurve: AppMotion.exit,
          child: SingleChildScrollView(
            key: ValueKey(_index),
            padding: const EdgeInsets.all(AppSpacing.screen),
            child: _content(),
          ),
        ),
      ),
      // Inside the body (not bottomNavigationBar) so it moves above the keyboard while writing.
      SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.md),
          child: BfPillButton(
            label: _step.kind == _Kind.intro
                ? 'Start'
                : last
                    ? 'See my result'
                    : 'Next',
            trailingIcon: Icons.arrow_forward_rounded,
            onPressed: _canContinue ? _next : null,
          ),
        ),
      ),
    ]);
  }

  Widget _content() {
    final step = _step;
    return switch (step.kind) {
      _Kind.intro => Padding(
          padding: const EdgeInsets.only(top: AppSpacing.huge),
          child: SectionIntro(section: step.section, itemCount: step.total),
        ),
      _Kind.choice => ChoiceStep(
          question: step.question!,
          selected: _answers.choices[step.question!.id],
          onSelect: (i) => setState(() => _answers.choices[step.question!.id] = i),
        ),
      _Kind.writing => WritingStep(prompt: _test!.writing, controller: _writing),
      _Kind.speaking => SpeakingStep(
          sentence: step.sentence!,
          recordState: _record,
          waveform: _test!.waveform,
          onRecordTap: _onRecordTap,
        ),
    };
  }
}

/// "Analysing" while the repository scores the test: the mascot thinks and short hints rotate,
/// so the learner sees what is being checked.
class _Checking extends StatefulWidget {
  const _Checking();

  static const hints = [
    'Counting the words you know…',
    'Looking at your grammar…',
    'Reading your writing…',
    'Listening to your pronunciation…',
    'Building your plan…',
  ];
  static const Duration hintTime = Duration(milliseconds: 1400);

  @override
  State<_Checking> createState() => _CheckingState();
}

class _CheckingState extends State<_Checking> {
  int _hint = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(_Checking.hintTime, (_) {
      if (mounted) setState(() => _hint = (_hint + 1) % _Checking.hints.length);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.screen),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const BfImageMascot(mood: MascotMood.thinking, size: 140),
          const SizedBox(height: AppSpacing.xl),
          const BfHeroTitle('Analysing your answers', center: true),
          const SizedBox(height: AppSpacing.sm),
          AnimatedSwitcher(
            duration: AppMotion.base,
            child: Text(_Checking.hints[_hint],
                key: ValueKey(_hint), style: AppText.body, textAlign: TextAlign.center),
          ),
          const SizedBox(height: AppSpacing.lg),
          const SizedBox(width: 160, child: LinearProgressIndicator()),
        ]),
      ),
    );
  }
}
