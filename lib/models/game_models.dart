import 'dart:math' as math;
import 'dart:ui';

/// Visual wood material styles used for planks.
enum WoodStyle { mahogany, oak, honey, cedar }

/// Visual shape silhouette for wooden pieces (World 2+ introduces plate & triangle).
enum PlankShape { bar, plate, triangle }

/// A circular hole drilled into the wooden backing board.
class BoardHole {
  final String id;
  final Offset pos;
  bool hasScrew;
  bool isLocked;
  int iceHits;
  int? bombMovesLeft;

  BoardHole({
    required this.id,
    required this.pos,
    this.hasScrew = false,
    this.isLocked = false,
    this.iceHits = 0,
    this.bombMovesLeft,
  });

  BoardHole copyWith({
    bool? hasScrew,
    bool? isLocked,
    int? iceHits,
    int? bombMovesLeft,
  }) {
    return BoardHole(
      id: id,
      pos: pos,
      hasScrew: hasScrew ?? this.hasScrew,
      isLocked: isLocked ?? this.isLocked,
      iceHits: iceHits ?? this.iceHits,
      bombMovesLeft: bombMovesLeft ?? this.bombMovesLeft,
    );
  }
}

/// Static definition of a wooden plank in virtual board coordinates (360 x 480).
class PlankDef {
  final String id;
  final int layer;
  final WoodStyle woodStyle;
  final Offset initialCenter;
  final double length;
  final double width;
  final double initialAngle; // radians
  final List<double> localHoleX;
  final List<String> initialHoleIds;
  final bool hasKey;
  final PlankShape shape;

  const PlankDef({
    required this.id,
    required this.layer,
    required this.woodStyle,
    required this.initialCenter,
    required this.length,
    required this.width,
    required this.initialAngle,
    required this.localHoleX,
    required this.initialHoleIds,
    this.hasKey = false,
    this.shape = PlankShape.bar,
  });

  /// Constructs a plank whose holes align *exactly* with the given board holes.
  factory PlankDef.fromHoles({
    required String id,
    required List<String> holeIds,
    required Map<String, Offset> holePositions,
    required int layer,
    required WoodStyle woodStyle,
    double width = 34.0,
    double endPadding = 22.0,
    bool hasKey = false,
    PlankShape shape = PlankShape.bar,
  }) {
    assert(holeIds.length >= 2, 'Plank must span at least 2 holes');
    final first = holePositions[holeIds.first]!;
    final last = holePositions[holeIds.last]!;
    final dx = last.dx - first.dx;
    final dy = last.dy - first.dy;
    final span = math.sqrt(dx * dx + dy * dy);
    final angle = math.atan2(dy, dx);
    final center = Offset((first.dx + last.dx) / 2, (first.dy + last.dy) / 2);
    final cosA = math.cos(angle);
    final sinA = math.sin(angle);

    final localX = <double>[];
    for (final hid in holeIds) {
      final p = holePositions[hid]!;
      final rx = p.dx - center.dx;
      final ry = p.dy - center.dy;
      localX.add(rx * cosA + ry * sinA);
    }

    return PlankDef(
      id: id,
      layer: layer,
      woodStyle: woodStyle,
      initialCenter: center,
      length: span + endPadding * 2,
      width: width,
      initialAngle: angle,
      localHoleX: localX,
      initialHoleIds: List<String>.unmodifiable(holeIds),
      hasKey: hasKey,
      shape: shape,
    );
  }
}

/// Mutable runtime state of a plank during gameplay.
class PlankState {
  final PlankDef def;
  Offset center;
  double angle;
  double vx;
  double vy;
  double omega;
  final Map<String, double> attachedPins; // boardHoleId -> localHoleX
  bool removed;
  double opacity;
  int collisionGroup;

  PlankState({
    required this.def,
    required this.center,
    required this.angle,
    this.vx = 0,
    this.vy = 0,
    this.omega = 0,
    required this.attachedPins,
    this.removed = false,
    this.opacity = 1.0,
    this.collisionGroup = 0,
  });

  factory PlankState.fromDef(PlankDef def) {
    final pins = <String, double>{};
    for (var i = 0; i < def.initialHoleIds.length; i++) {
      pins[def.initialHoleIds[i]] = def.localHoleX[i];
    }
    return PlankState(
      def: def,
      center: def.initialCenter,
      angle: def.initialAngle,
      attachedPins: pins,
    );
  }

  PlankState clone() {
    return PlankState(
      def: def,
      center: center,
      angle: angle,
      vx: vx,
      vy: vy,
      omega: omega,
      attachedPins: Map<String, double>.from(attachedPins),
      removed: removed,
      opacity: opacity,
      collisionGroup: collisionGroup,
    );
  }
}

/// Definition of a complete playable level.
class LevelDef {
  final int number;
  final String title;
  final int timeLimitSeconds;
  final List<BoardHole> holes;
  final List<PlankDef> planks;

  const LevelDef({
    required this.number,
    required this.title,
    required this.timeLimitSeconds,
    required this.holes,
    required this.planks,
  });
}

/// Active animation of a screw flying from one hole to another.
class ScrewTransferAnim {
  final Offset from;
  final Offset to;
  final String targetHoleId;
  double progress;

  ScrewTransferAnim({
    required this.from,
    required this.to,
    required this.targetHoleId,
    this.progress = 0.0,
  });
}

/// Small decorative sparkle particle emitted when unscrewing or dropping planks.
class SparkleParticle {
  Offset pos;
  Offset vel;
  double life; // 1.0 down to 0.0
  double size;
  Color color;

  SparkleParticle({
    required this.pos,
    required this.vel,
    this.life = 1.0,
    this.size = 4.0,
    required this.color,
  });
}

/// Floating feedback text (e.g. "COMBO x2!", "CRACK!", "DEFUSED!").
class FloatingPopup {
  Offset pos;
  final String text;
  final Color color;
  double life; // 1.0 down to 0.0

  FloatingPopup({
    required this.pos,
    required this.text,
    required this.color,
    this.life = 1.0,
  });
}

/// Snapshot of board state used for Undo.
class MoveSnapshot {
  final Map<String, bool> holeScrews;
  final Map<String, bool> holeLocked;
  final Map<String, int> holeIce;
  final Map<String, int?> holeBombs;
  final List<PlankState> planks;

  MoveSnapshot({
    required this.holeScrews,
    required this.holeLocked,
    required this.holeIce,
    required this.holeBombs,
    required this.planks,
  });
}
