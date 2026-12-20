import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_shadows.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/widgets.dart';
import '../data/journey.dart';
import 'journey_node.dart';
import 'journey_painter.dart';

/// The scrolling River Road: scenery (parallax), road (painter), zone banners, stops and the mascot.
/// Opens scrolled to "you are here"; when that stop moves forward the mascot hops there in an arc.
class JourneyMap extends StatefulWidget {
  const JourneyMap({super.key, required this.nodes, required this.onNodeTap, this.bottomClearance = 0});

  final List<JourneyNode> nodes;
  final ValueChanged<JourneyNode> onNodeTap;
  final double bottomClearance;

  @override
  State<JourneyMap> createState() => _JourneyMapState();
}

class _JourneyMapState extends State<JourneyMap> with SingleTickerProviderStateMixin {
  final _scroll = ScrollController();
  late final AnimationController _jump;
  late int _from = currentNodeIndex(widget.nodes);
  late int _to = _from;
  JourneyLayout? _layout;
  bool _scrolledOnce = false;

  static const double _mascotSize = 56;
  static const double _arcHeight = 80;

  @override
  void initState() {
    super.initState();
    _jump = AnimationController(vsync: this, duration: AppMotion.jump, value: 1);
  }

  @override
  void didUpdateWidget(JourneyMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = currentNodeIndex(widget.nodes);
    if (next != _to) {
      _from = _to;
      _to = next;
      if (BfMotion.of(context)) {
        _jump.forward(from: 0);
      } else {
        _jump.value = 1;
      }
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToCurrent(animate: true));
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    _jump.dispose();
    super.dispose();
  }

  void _scrollToCurrent({required bool animate}) {
    final layout = _layout;
    if (layout == null || !_scroll.hasClients) return;
    final target = layout.scrollOffsetFor(_to, _scroll.position.viewportDimension);
    if (animate && BfMotion.of(context)) {
      _scroll.animateTo(target, duration: AppMotion.celebrate, curve: AppMotion.standard);
    } else {
      _scroll.jumpTo(target);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final layout = JourneyLayout(width: box.maxWidth, nodes: widget.nodes);
      _layout = layout;
      if (!_scrolledOnce) {
        _scrolledOnce = true;
        // Start at A1 (bottom), then glide up to "you are here".
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!_scroll.hasClients) return;
          _scroll.jumpTo(_scroll.position.maxScrollExtent);
          _scrollToCurrent(animate: true);
        });
      }
      return SingleChildScrollView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        child: SizedBox(
          width: box.maxWidth,
          height: layout.height + widget.bottomClearance / 2,
          child: Stack(clipBehavior: Clip.none, children: [
            ..._scenery(layout, box),
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: JourneyPainter(layout: layout, nodes: widget.nodes, travelledTo: _to),
                ),
              ),
            ),
            ..._banners(layout),
            for (var i = 0; i < widget.nodes.length; i++) _node(layout, i),
            _mascot(layout),
          ]),
        ),
      );
    });
  }

  Widget _node(JourneyLayout layout, int i) {
    final node = widget.nodes[i];
    final c = layout.center(i);
    final s = JourneyNodeView.sizeOf(node);
    const labelWidth = 120.0;
    return Positioned(
      left: c.dx - labelWidth / 2,
      top: c.dy - s / 2,
      width: labelWidth,
      child: Center(child: JourneyNodeView(node: node, onTap: () => widget.onNodeTap(node))),
    );
  }

  List<Widget> _banners(JourneyLayout layout) => [
        for (var i = 0; i < widget.nodes.length; i++)
          if (layout.isZoneStart(i))
            Positioned(
              left: 0,
              right: 0,
              top: layout.center(i).dy + JourneyLayout.spacing * 0.5,
              child: Center(child: _ZoneBanner(zone: widget.nodes[i].zone)),
            ),
      ];

  /// Scenery icons on both sides of each zone, drifting slower than the road.
  List<Widget> _scenery(JourneyLayout layout, BoxConstraints box) {
    final viewport = MediaQuery.sizeOf(context).height;
    final widgets = <Widget>[];
    for (final zone in JourneyZone.values) {
      final indexes = [for (var i = 0; i < widget.nodes.length; i++) if (widget.nodes[i].zone == zone) i];
      if (indexes.isEmpty) continue;
      for (var k = 0; k < indexes.length; k++) {
        final c = layout.center(indexes[k]);
        final leftSide = c.dx > box.maxWidth / 2;          // put scenery on the far side of the road
        final icon = zone.scenery[k % zone.scenery.length];
        widgets.add(Positioned(
          top: c.dy - 20,
          left: leftSide ? AppSpacing.sm + (k % 2) * AppSpacing.lg : null,
          right: leftSide ? null : AppSpacing.sm + (k % 2) * AppSpacing.lg,
          child: BfParallax(
            controller: _scroll,
            origin: c.dy - viewport / 2,
            factor: 0.85,
            child: ExcludeSemantics(
              child: Icon(icon, size: 34 + (k % 3) * 6.0, color: AppColors.tint),
            ),
          ),
        ));
      }
    }
    return widgets;
  }

  Widget _mascot(JourneyLayout layout) {
    return AnimatedBuilder(
      animation: _jump,
      builder: (context, child) {
        final t = AppMotion.arc.transform(_jump.value);
        final from = layout.center(_from.clamp(0, layout.count - 1));
        final to = layout.center(_to.clamp(0, layout.count - 1));
        final pos = JumpPose.arcPoint(from, to, t, _arcHeight);
        final pose = JumpPose.at(_jump.value);
        final onLeft = pos.dx > layout.width / 2;
        final dx = onLeft ? -JourneyNodeView.currentSize / 2 - _mascotSize : JourneyNodeView.currentSize / 2;
        return Positioned(
          left: pos.dx + dx,
          top: pos.dy - _mascotSize,
          child: IgnorePointer(
            child: Transform(
              alignment: Alignment.bottomCenter,
              transform: Matrix4.diagonal3Values(pose.scaleX, pose.scaleY, 1),
              child: child,
            ),
          ),
        );
      },
      child: const BfImageMascot(size: _mascotSize, mood: MascotMood.happy),
    );
  }
}

class _ZoneBanner extends StatelessWidget {
  const _ZoneBanner({required this.zone});

  final JourneyZone zone;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          boxShadow: AppShadows.soft,
          border: Border.all(color: AppColors.outline),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(zone.scenery.first, size: 18, color: AppColors.primary),
          const SizedBox(width: AppSpacing.xs),
          Text(zone.title, style: AppText.labelSm.copyWith(color: AppColors.ink)),
        ]),
      ),
    );
  }
}
