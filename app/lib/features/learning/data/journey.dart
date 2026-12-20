import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/constants/cefr.dart';
import '../learning_models.dart';

/// The five zones of the "River Road", one per CEFR band.
enum JourneyZone {
  a1('A1', 'Village', [Icons.cottage_rounded, Icons.park_rounded, Icons.pets_rounded]),
  a2('A2', 'Market Town', [Icons.storefront_rounded, Icons.local_cafe_rounded, Icons.directions_bike_rounded]),
  b1('B1', 'Riverside', [Icons.sailing_rounded, Icons.anchor_rounded, Icons.water_rounded]),
  b2('B2', 'Highlands', [Icons.landscape_rounded, Icons.forest_rounded, Icons.hiking_rounded]),
  c1('C1', 'Skyline', [Icons.location_city_rounded, Icons.apartment_rounded, Icons.flight_rounded]);

  const JourneyZone(this.band, this.name, this.scenery);

  final String band;
  final String name;
  final List<IconData> scenery;

  String get title => '$band · $name';
}

enum NodeKind { level, quiz, checkpoint }

/// done = finished, current = you are here, open = ready to take (a quiz), locked = not yet.
enum NodeStatus { done, current, open, locked }

class JourneyNode {
  const JourneyNode({
    required this.zone,
    required this.kind,
    required this.status,
    required this.title,
    this.levelNumber,
  });

  final JourneyZone zone;
  final NodeKind kind;
  final NodeStatus status;
  final String title;
  final int? levelNumber;

  String get heroTag => 'journey-node-${zone.band}-$title';
}

/// Turns the REAL learning data (current band path + current level) into the whole road A1 → C1.
/// Bands below the current one are finished, bands above are locked. Pure: unit-tested.
List<JourneyNode> buildJourney(LearningPath path, CurrentLevel current) {
  final bandIndex = cefrIndex(path.cefrBand);
  final nodes = <JourneyNode>[];
  for (final zone in JourneyZone.values) {
    final z = zone.index;
    if (z == bandIndex) {
      for (final level in path.levels) {
        final status = switch (level.status) {
          'done' => NodeStatus.done,
          'current' => NodeStatus.current,
          _ => NodeStatus.locked,
        };
        nodes.add(JourneyNode(
            zone: zone, kind: NodeKind.level, status: status, title: level.title, levelNumber: level.levelNumber));
        if (status == NodeStatus.current) {
          nodes.add(JourneyNode(
            zone: zone,
            kind: NodeKind.quiz,
            status: current.quizUnlocked ? NodeStatus.open : NodeStatus.locked,
            title: 'Level ${level.levelNumber} quiz',
            levelNumber: level.levelNumber,
          ));
        }
      }
    } else {
      for (var p = 1; p <= current.levelsInBand; p++) {
        nodes.add(JourneyNode(
          zone: zone,
          kind: NodeKind.level,
          status: z < bandIndex ? NodeStatus.done : NodeStatus.locked,
          title: '${zone.name} stop $p',
        ));
      }
    }
    nodes.add(JourneyNode(
      zone: zone,
      kind: NodeKind.checkpoint,
      status: z < bandIndex ? NodeStatus.done : NodeStatus.locked,
      title: '${zone.band} checkpoint',
    ));
  }
  return nodes;
}

/// Index of the "you are here" node (the current level; the quiz node when it is open).
int currentNodeIndex(List<JourneyNode> nodes) {
  final open = nodes.indexWhere((n) => n.status == NodeStatus.open);
  if (open >= 0) return open;
  final current = nodes.indexWhere((n) => n.status == NodeStatus.current);
  return current < 0 ? 0 : current;
}

/// Where everything sits on the map. The road starts at the BOTTOM (A1) and climbs to C1.
class JourneyLayout {
  JourneyLayout({required this.width, required List<JourneyNode> nodes})
      : count = nodes.length,
        _zoneStarts = [for (var i = 0; i < nodes.length; i++) i == 0 || nodes[i].zone != nodes[i - 1].zone] {
    var y = bottomPadding;
    final fromBottom = <double>[];
    for (var i = 0; i < count; i++) {
      if (_zoneStarts[i] && i > 0) y += zoneGap;
      fromBottom.add(y);
      y += spacing;
    }
    height = y - spacing + topPadding;
    _centers = [
      for (var i = 0; i < count; i++) Offset(xFor(i, width), height - fromBottom[i]),
    ];
  }

  final double width;
  final int count;
  final List<bool> _zoneStarts;
  late final double height;
  late final List<Offset> _centers;

  static const double spacing = 112;        // between two stops
  static const double zoneGap = 96;         // extra room for a zone banner
  static const double bottomPadding = 140;  // room for the nav bar and the first banner
  static const double topPadding = 120;

  /// Gentle left–right meander, never closer than [edge] px to the sides.
  static double xFor(int i, double width) {
    final amplitude = math.min(width * 0.26, 110.0);
    return width / 2 + amplitude * math.sin(i * 0.95);
  }

  static const double edge = 32;

  Offset center(int i) => _centers[i];
  List<Offset> get centers => List.unmodifiable(_centers);
  bool isZoneStart(int i) => _zoneStarts[i];

  /// Smooth road through all stops (Catmull-Rom turned into cubic Béziers).
  /// [upTo] stops the road at that stop (for the "already travelled" part).
  Path road({int? upTo}) => smoothPath(_centers.sublist(0, ((upTo ?? count - 1) + 1).clamp(1, count)));

  static Path smoothPath(List<Offset> points) {
    final path = Path();
    if (points.isEmpty) return path;
    path.moveTo(points.first.dx, points.first.dy);
    for (var i = 0; i < points.length - 1; i++) {
      final p0 = points[math.max(i - 1, 0)];
      final p1 = points[i];
      final p2 = points[i + 1];
      final p3 = points[math.min(i + 2, points.length - 1)];
      final c1 = p1 + (p2 - p0) / 6;
      final c2 = p2 - (p3 - p1) / 6;
      path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
    }
    return path;
  }

  /// Scroll offset that puts stop [i] in the middle of a viewport of [viewport] px.
  double scrollOffsetFor(int i, double viewport) =>
      (center(i).dy - viewport / 2).clamp(0.0, math.max(0.0, height - viewport));
}
