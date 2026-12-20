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
import 'conversation_screen.dart';
import 'speaking_history_screen.dart';

/// AI Speaking, assistant layout: a big purple card with the AI's glowing orb, a speech chip
/// and a mic row; a pill input "Ask me anything…" with level suggestion pills; then the list
/// of real-life situations to talk about.
class SpeakingHomeScreen extends StatefulWidget {
  const SpeakingHomeScreen({super.key, this.repository});

  final SpeakingRepository? repository;

  @override
  State<SpeakingHomeScreen> createState() => _SpeakingHomeScreenState();
}

class _SpeakingHomeScreenState extends State<SpeakingHomeScreen> {
  late final SpeakingRepository _repository = widget.repository ?? speakingRepository();
  late Future<List<SpeakingScenario>> _future = _repository.scenarios();
  final _inputFocus = FocusNode();
  static const _all = 'All levels';
  String _band = _all;
  int _pick = 0;              // which situation the mic starts

  @override
  void dispose() {
    _inputFocus.dispose();
    super.dispose();
  }

  void _reload() {
    final next = _repository.scenarios();
    setState(() {
      _future = next;
    });
  }

  void _open(SpeakingScenario s) =>
      BfRoutes.pushFullScreen<void>(context, ConversationScreen(scenario: s, repository: _repository));

  void _history() => BfRoutes.push(context, SpeakingHistoryScreen(repository: _repository));

  /// Typed text picks the situation that mentions one of its words; otherwise the current one.
  void _ask(String text, List<SpeakingScenario> list) {
    final words = text.toLowerCase().split(RegExp(r'\W+')).where((w) => w.length > 3);
    final match = list.where((s) {
      final about = '${s.title} ${s.subtitle}'.toLowerCase();
      return words.any(about.contains);
    });
    _open(match.isNotEmpty ? match.first : list[_pick % list.length]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: bfAppBar(context, title: 'AI Speaking'),
      body: BfFutureView<List<SpeakingScenario>>(
        future: _future,
        onRetry: _reload,
        isEmpty: (scenarios) => scenarios.isEmpty,
        emptyTitle: 'No situations yet',
        builder: (context, scenarios) {
          final bands = [_all, ...{for (final s in scenarios) s.band}];
          final list = _band == _all ? scenarios : scenarios.where((s) => s.band == _band).toList();
          final current = list.isEmpty ? null : list[_pick % list.length];
          return ListView(
            padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
                child: _AssistantCard(
                  topic: current?.subtitle,
                  onHistory: _history,
                  onMic: current == null ? null : () => _open(current),
                  onType: () => _inputFocus.requestFocus(),
                  onShuffle: list.length < 2 ? null : () => setState(() => _pick++),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
                child: BfPillInput(
                  hint: 'Ask me anything…',
                  focusNode: _inputFocus,
                  maxLength: 200,
                  actionTooltip: 'Start talking',
                  onSend: list.isEmpty ? (_) {} : (text) => _ask(text, list),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              BfSuggestionPills(
                items: bands,
                active: _band,
                onTap: (band) => setState(() {
                  _band = band;
                  _pick = 0;
                }),
              ),
              const SizedBox(height: AppSpacing.section),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const BfSectionHeader(overline: 'SCENARIOS', title: 'Choose a situation'),
                  const SizedBox(height: AppSpacing.sm),
                  for (final (i, s) in list.indexed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: BfEntrance(
                        index: i,
                        child: BfCard(
                          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
                          child: BfListTile(
                            icon: s.icon,
                            title: s.title,
                            subtitle: '${s.subtitle} · about ${s.minutes} min',
                            trailing: BfLevelBadge(s.band),
                            onTap: () => _open(s),
                          ),
                        ),
                      ),
                    ),
                ]),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// The big purple assistant card.
class _AssistantCard extends StatelessWidget {
  const _AssistantCard({
    required this.topic,
    required this.onHistory,
    required this.onMic,
    required this.onType,
    required this.onShuffle,
  });

  final String? topic;
  final VoidCallback onHistory;
  final VoidCallback? onMic;
  final VoidCallback onType;
  final VoidCallback? onShuffle;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.xl);
    return Container(
      decoration: BoxDecoration(gradient: AppColors.primaryGradient, borderRadius: radius, boxShadow: AppShadows.soft),
      child: ClipRRect(
        borderRadius: radius,
        child: CustomPaint(
          painter: const BfSwirlPainter(opacity: 0.16),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(children: [
              Row(children: [
                const _AvatarPair(),
                const Spacer(),
                BfRoundIconButton(
                  icon: Icons.history_rounded,
                  tooltip: 'Speaking history',
                  variant: BfRoundVariant.glass,
                  size: 44,
                  onPressed: onHistory,
                ),
              ]),
              const SizedBox(height: AppSpacing.md),
              const _Orb(size: 150),
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
                decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(AppRadius.pill)),
                child: Text('Hi! How can I assist?', textAlign: TextAlign.center, style: AppText.label),
              ),
              if (topic != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text('Today: $topic',
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.bodySm.copyWith(color: AppColors.onPrimaryMuted)),
              ],
              const SizedBox(height: AppSpacing.lg),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                BfRoundIconButton(
                  icon: Icons.keyboard_outlined,
                  tooltip: 'Type instead',
                  variant: BfRoundVariant.glass,
                  onPressed: onType,
                ),
                const SizedBox(width: AppSpacing.lg),
                _MicButton(onPressed: onMic),
                const SizedBox(width: AppSpacing.lg),
                BfRoundIconButton(
                  icon: Icons.shuffle_rounded,
                  tooltip: 'Another situation',
                  variant: BfRoundVariant.glass,
                  onPressed: onShuffle,
                ),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}

/// The AI (mascot) and the learner, overlapping.
class _AvatarPair extends StatelessWidget {
  const _AvatarPair();

  static const double _size = 44;

  @override
  Widget build(BuildContext context) {
    Widget ring(Widget child) => Container(
          width: _size,
          height: _size,
          decoration: BoxDecoration(
            color: AppColors.surface,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.surface, width: 2),
          ),
          child: ClipOval(child: child),
        );
    return ExcludeSemantics(
      child: SizedBox(
        width: _size * 1.7,
        height: _size,
        child: Stack(children: [
          ring(const Center(child: BfImageMascot(mood: MascotMood.wave, size: _size - 6))),
          Positioned(left: _size * 0.7, child: ring(const BfAvatar(name: 'You', size: _size))),
        ]),
      ),
    );
  }
}

/// The big white mic in the middle of the card.
class _MicButton extends StatelessWidget {
  const _MicButton({required this.onPressed});

  final VoidCallback? onPressed;

  static const double size = 80;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Start talking',
      child: BfPressable(
        onTap: onPressed,
        semanticLabel: 'Start talking',
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: AppColors.surface,
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: AppColors.navDark.withValues(alpha: 0.18), blurRadius: 24, offset: const Offset(0, 10))],
          ),
          child: const Icon(Icons.mic_none_rounded, size: 36, color: AppColors.primary),
        ),
      ),
    );
  }
}

/// A soft glowing orb that breathes (1.00 → 1.06) while motion is allowed.
class _Orb extends StatefulWidget {
  const _Orb({required this.size});

  final double size;

  @override
  State<_Orb> createState() => _OrbState();
}

class _OrbState extends State<_Orb> with SingleTickerProviderStateMixin {
  late final AnimationController _breath = AnimationController(vsync: this, duration: AppMotion.pulse);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (BfMotion.of(context)) {
      if (!_breath.isAnimating) _breath.repeat(reverse: true);
    } else {
      _breath.stop();
    }
  }

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return ExcludeSemantics(
      child: SizedBox(
        width: s,
        height: s,
        child: AnimatedBuilder(
          animation: _breath,
          builder: (context, _) {
            final t = Curves.easeInOut.transform(_breath.value);
            return Stack(alignment: Alignment.center, children: [
              // Outer glow.
              Container(
                width: s * (0.92 + 0.08 * t),
                height: s * (0.92 + 0.08 * t),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [
                    AppColors.onPrimary.withValues(alpha: 0.35 + 0.1 * t),
                    AppColors.tint.withValues(alpha: 0.25),
                    AppColors.tint.withValues(alpha: 0),
                  ], stops: const [0.0, 0.55, 1.0]),
                ),
              ),
              // Core.
              Transform.scale(
                scale: 1 + 0.06 * t,
                child: Container(
                  width: s * 0.5,
                  height: s * 0.5,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const RadialGradient(
                      center: Alignment(-0.3, -0.35),
                      colors: [AppColors.surface, AppColors.tint, AppColors.mid],
                      stops: [0.0, 0.45, 1.0],
                    ),
                    boxShadow: [BoxShadow(color: AppColors.onPrimary.withValues(alpha: 0.45), blurRadius: 30)],
                  ),
                ),
              ),
            ]);
          },
        ),
      ),
    );
  }
}
