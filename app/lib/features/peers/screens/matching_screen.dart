import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/navigation/bf_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/widgets.dart';
import '../data/peer_models.dart';
import '../data/peer_repository.dart';
import 'match_found_screen.dart';
import 'no_peers_screen.dart';

/// Searching for a partner: a radar sweep around the mascot while the queue looks for a match.
/// Found → Match found. Nobody online → the cold-start screen.
class MatchingScreen extends StatefulWidget {
  const MatchingScreen({super.key, required this.preferences, required this.repository});

  final PeerPreferences preferences;
  final PeerRepository repository;

  @override
  State<MatchingScreen> createState() => _MatchingScreenState();
}

class _MatchingScreenState extends State<MatchingScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _sweep;
  bool _cancelled = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _sweep = AnimationController(vsync: this, duration: AppMotion.wave);
    _search();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (BfMotion.of(context)) {
      if (!_sweep.isAnimating) _sweep.repeat();
    } else {
      _sweep.stop();
    }
  }

  @override
  void dispose() {
    _cancelled = true;
    _sweep.dispose();
    super.dispose();
  }

  void _retry() {
    setState(() => _error = null);
    _search();
  }

  Future<void> _search() async {
    try {
      final match = await widget.repository.findMatch(widget.preferences);
      if (_cancelled || !mounted) return;
      if (match == null) {
        BfRoutes.fadeTo<void>(context, NoPeersScreen(preferences: widget.preferences, repository: widget.repository), replace: true);
      } else {
        BfRoutes.fadeTo<void>(context, MatchFoundScreen(match: match, repository: widget.repository), replace: true);
      }
    } catch (error) {
      if (!_cancelled && mounted) setState(() => _error = friendlyError(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.preferences;
    return Scaffold(
      appBar: bfAppBar(context, title: 'Finding a partner'),
      body: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.screen),
          child: Column(children: [
            const Spacer(),
            SizedBox(
              width: 240,
              height: 240,
              child: Stack(alignment: Alignment.center, children: [
                AnimatedBuilder(
                  animation: _sweep,
                  builder: (context, _) => CustomPaint(size: const Size.square(240), painter: RadarSweepPainter(_sweep.value)),
                ),
                BfImageMascot(mood: _error == null ? MascotMood.thinking : MascotMood.sad, size: 104),
              ]),
            ),
            const SizedBox(height: AppSpacing.xl),
            BfHeroTitle(
              _error == null ? 'Looking for a ${p.partnerRole.toLowerCase()}…' : 'Search stopped',
              center: true,
              subtitle: _error ?? '${p.scenario.title} · ${p.level.label} · ${p.minutes} min',
            ),
            const Spacer(),
            if (_error != null) ...[
              BfPillButton(label: 'Try again', onPressed: _retry),
              const SizedBox(height: AppSpacing.xs),
            ],
            BfPillButton(
              label: 'Cancel',
              variant: BfPillVariant.ghost,
              onPressed: () {
                _cancelled = true;
                Navigator.of(context).pop();
              },
            ),
          ]),
        ),
      ),
    );
  }
}

/// Rings plus a rotating sweep. [t] is 0..1 for one turn.
class RadarSweepPainter extends CustomPainter {
  RadarSweepPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = AppColors.outline;
    for (final f in [0.45, 0.7, 1.0]) {
      canvas.drawCircle(c, r * f - 1, ring);
    }
    final start = 2 * math.pi * t;
    final sweep = Paint()
      ..shader = SweepGradient(
        startAngle: 0,
        endAngle: math.pi / 2,
        colors: [AppColors.mid.withValues(alpha: 0), AppColors.mid.withValues(alpha: 0.45)],
        transform: GradientRotation(start),
      ).createShader(Rect.fromCircle(center: c, radius: r));
    canvas.drawArc(Rect.fromCircle(center: c, radius: r), start, math.pi / 2, true, sweep);
    // A pulse that grows out once per turn.
    canvas.drawCircle(c, r * t, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = AppColors.tint.withValues(alpha: (1 - t) * 0.6));
  }

  @override
  bool shouldRepaint(RadarSweepPainter old) => old.t != t;
}
