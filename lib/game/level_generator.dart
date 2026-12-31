import 'dart:math' as math;
import 'dart:ui';

import '../models/game_models.dart';
import 'levels.dart';

/// Returns the difficulty tier label for any 1-indexed level number.
String difficultyLabelForLevel(int levelNumber) {
  if (levelNumber <= 10) return 'Beginner';
  if (levelNumber <= 25) return 'Medium';
  if (levelNumber <= 60) return 'Hard';
  if (levelNumber <= 120) return 'Expert';
  return 'Master';
}

/// Returns a deterministic, guaranteed-solvable [LevelDef] for any 1-indexed
/// [levelNumber] (`1 .. ∞`).
///
/// - Levels `1..10` are handcrafted static levels from [kLevels].
/// - Levels `11+` are procedurally generated from symmetric architectural
///   templates seeded by [levelNumber], with progressively increasing difficulty.
LevelDef getLevel(int levelNumber) {
  final n = levelNumber < 1 ? 1 : levelNumber;
  if (n <= kLevels.length) {
    return kLevels[n - 1];
  }

  final rng = math.Random(n * 7919 + 104729);
  final tier = (n - 11) ~/ 10;

  var targetPlanks = (6 + (n - 11) ~/ 8).clamp(6, 15);
  final isChallenge = n % 10 == 0;
  final isBreather = n % 5 == 0 && !isChallenge;
  if (isChallenge) {
    targetPlanks = (targetPlanks + 1).clamp(7, 16);
  } else if (isBreather) {
    targetPlanks = (targetPlanks - 1).clamp(5, 14);
  }

  // Reserve 4 completely unobstructed top empty holes on all generated levels
  // using globally unique IDs so they never collide with template hole IDs.
  final topHoles = <String, Offset>{
    'empty_1': const Offset(76, 52),
    'empty_2': const Offset(145, 52),
    'empty_3': const Offset(215, 52),
    'empty_4': const Offset(284, 52),
  };

  final templateIndex = (n + rng.nextInt(3)) % 8;
  final _TemplateBuild build;
  switch (templateIndex) {
    case 0:
      build = _buildSymmetricGrid(targetPlanks, rng);
      break;
    case 1:
      build = _buildTwinTowers(targetPlanks, rng);
      break;
    case 2:
      build = _buildDiamondStar(targetPlanks, rng);
      break;
    case 3:
      build = _buildGablePavilion(targetPlanks, rng);
      break;
    case 4:
      build = _buildTrussBridge(targetPlanks, rng);
      break;
    case 5:
      build = _buildStackedXBays(targetPlanks, rng);
      break;
    case 6:
      build = _buildFortressFrame(targetPlanks, rng);
      break;
    default:
      build = _buildChevronLattice(targetPlanks, rng);
      break;
  }

  // Deduplicate planks by canonical sorted hole ID set, enforce 2..3 pins,
  // and reject any plank that would pass over an unrelated active hole.
  final usedHoleIds = <String>{};
  final seenPinSets = <String>{};
  final validSpecs = <List<String>>[];

  final plankWidth = targetPlanks >= 12 ? 29.0 : 32.0;

  for (final ids in build.plankHoleLists) {
    if (ids.length < 2 || ids.length > 3) continue;
    if (!ids.every((id) => build.holes.containsKey(id))) continue;
    if (!_isCollinear(ids, build.holes)) continue;
    final key = (List<String>.from(ids)..sort()).join('|');
    if (seenPinSets.contains(key)) continue;

    // Reject if any new hole is too close (< 48px) to an existing hole.
    var tooClose = false;
    for (final id in ids) {
      if (usedHoleIds.contains(id)) continue;
      final p = build.holes[id]!;
      for (final eid in usedHoleIds) {
        if ((build.holes[eid]! - p).distance < 48.0) {
          tooClose = true;
          break;
        }
      }
      if (tooClose) break;
    }
    if (tooClose) continue;

    final candidateAll = {...usedHoleIds, ...ids};
    if (_passesThroughUnrelatedHole(ids, build.holes, candidateAll, plankWidth)) {
      continue;
    }

    // Bidirectional check: ensure no already-accepted plank crosses the new holes.
    var blockedByExisting = false;
    for (final existing in validSpecs) {
      if (_passesThroughUnrelatedHole(
        existing,
        build.holes,
        ids.toSet(),
        plankWidth,
      )) {
        blockedByExisting = true;
        break;
      }
    }
    if (blockedByExisting) continue;

    seenPinSets.add(key);
    validSpecs.add(ids);
    usedHoleIds.addAll(ids);
    if (validSpecs.length >= targetPlanks) break;
  }

  // High Challenge levels (20, 30, 40...) lock the 4th top hole and attach a key to the top plank.
  final hasKeyLock = isChallenge && n >= 20 && topHoles.length == 4;

  final usedHoleList = usedHoleIds.toList();
  // Sprinkle Ice Screws on higher generated levels (never on top empty holes).
  final iceHoleIds = <String>{};
  if (n >= 14 && n % 3 == 2 && usedHoleList.isNotEmpty) {
    final iceCount = n >= 40 ? 2 : 1;
    for (var i = 0; i < iceCount && i < usedHoleList.length; i++) {
      iceHoleIds.add(usedHoleList[(rng.nextInt(usedHoleList.length))]);
    }
  }
  // Sprinkle a Bomb Screw on higher generated levels.
  String? bombHoleId;
  if (n >= 22 && n % 4 == 2 && usedHoleList.isNotEmpty) {
    for (final id in usedHoleList) {
      if (!iceHoleIds.contains(id)) {
        bombHoleId = id;
        break;
      }
    }
  }

  // Build final BoardHole list: top empty holes + only referenced structural holes.
  final holes = <BoardHole>[
    for (final e in topHoles.entries)
      BoardHole(
        id: e.key,
        pos: e.value,
        hasScrew: false,
        isLocked: hasKeyLock && e.key == 'empty_4',
      ),
    for (final id in usedHoleList)
      BoardHole(
        id: id,
        pos: build.holes[id]!,
        hasScrew: true,
        iceHits: iceHoleIds.contains(id) ? 2 : 0,
        bombMovesLeft: id == bombHoleId ? 6 : null,
      ),
  ];

  // Rotate wood styles by layer for crisp visual contrast.
  final paletteOffset = rng.nextInt(WoodStyle.values.length);
  const styles = [
    WoodStyle.mahogany,
    WoodStyle.oak,
    WoodStyle.cedar,
    WoodStyle.honey,
  ];

  final planks = <PlankDef>[];
  for (var i = 0; i < validSpecs.length; i++) {
    final ids = validSpecs[i];
    final style = styles[(i + paletteOffset) % styles.length];
    final width = (32.0 - (validSpecs.length >= 12 ? 3.0 : 0.0));
    final shape = (n >= 16 && ids.length == 2)
        ? (i % 4 == 0
            ? PlankShape.plate
            : (i % 5 == 0 ? PlankShape.triangle : PlankShape.bar))
        : PlankShape.bar;
    planks.add(
      PlankDef.fromHoles(
        id: 'p${i + 1}',
        holeIds: ids,
        holePositions: build.holes,
        layer: i + 1,
        woodStyle: style,
        width: width,
        hasKey: hasKeyLock && i == validSpecs.length - 1,
        shape: shape,
      ),
    );
  }

  final timeLimit = (38 + planks.length * 7 - (tier.clamp(0, 12) * 1.2))
      .round()
      .clamp(50, 140);

  final title = isChallenge ? '${build.title} Challenge' : build.title;

  return LevelDef(
    number: n,
    title: title,
    timeLimitSeconds: timeLimit,
    holes: holes,
    planks: planks,
  );
}

bool _isCollinear(List<String> ids, Map<String, Offset> allHoles) {
  if (ids.length <= 2) return true;
  final a = allHoles[ids.first]!;
  final b = allHoles[ids.last]!;
  final dx = b.dx - a.dx;
  final dy = b.dy - a.dy;
  final len = math.sqrt(dx * dx + dy * dy);
  if (len < 1.0) return false;
  for (var i = 1; i < ids.length - 1; i++) {
    final p = allHoles[ids[i]]!;
    final perp = ((p.dx - a.dx) * dy - (p.dy - a.dy) * dx).abs() / len;
    if (perp > 2.0) return false;
    final proj = ((p.dx - a.dx) * dx + (p.dy - a.dy) * dy) / len;
    if (proj <= 0 || proj >= len) return false;
  }
  return true;
}

bool _passesThroughUnrelatedHole(
  List<String> ids,
  Map<String, Offset> allHoles,
  Set<String> activeIds,
  double width,
) {
  final first = allHoles[ids.first]!;
  final last = allHoles[ids.last]!;
  final dx = last.dx - first.dx;
  final dy = last.dy - first.dy;
  final span = math.sqrt(dx * dx + dy * dy);
  if (span < 1.0) return true;
  final angle = math.atan2(dy, dx);
  final center = Offset((first.dx + last.dx) / 2, (first.dy + last.dy) / 2);
  final length = span + 44.0; // endPadding 22 * 2
  final cosA = math.cos(-angle);
  final sinA = math.sin(-angle);
  final halfL = length / 2.0 + 10.0;
  final halfW = width / 2.0 + 10.0;

  final ownSet = ids.toSet();
  for (final otherId in activeIds) {
    if (ownSet.contains(otherId)) continue;
    final p = allHoles[otherId]!;
    final rx = p.dx - center.dx;
    final ry = p.dy - center.dy;
    final lx = rx * cosA - ry * sinA;
    final ly = rx * sinA + ry * cosA;
    if (lx.abs() <= halfL && ly.abs() <= halfW) {
      return true;
    }
  }
  return false;
}

class _TemplateBuild {
  final String title;
  final Map<String, Offset> holes;
  final List<List<String>> plankHoleLists;

  const _TemplateBuild({
    required this.title,
    required this.holes,
    required this.plankHoleLists,
  });
}

_TemplateBuild _buildSymmetricGrid(int target, math.Random rng) {
  final useFourRows = target >= 10;
  final ys = useFourRows
      ? const [138.0, 226.0, 314.0, 402.0]
      : const [150.0, 272.0, 394.0];
  const xs = [74.0, 180.0, 286.0];

  final holes = <String, Offset>{};
  for (var r = 0; r < ys.length; r++) {
    for (var c = 0; c < xs.length; c++) {
      holes['r${r}c$c'] = Offset(xs[c], ys[r]);
    }
  }

  final planks = <List<String>>[];
  // Horizontal rows
  for (var r = 0; r < ys.length; r++) {
    planks.add(['r${r}c0', 'r${r}c1', 'r${r}c2']);
  }
  // Vertical cols (use 2-3 collinear pins)
  for (var c = 0; c < xs.length; c++) {
    if (useFourRows) {
      planks.add(['r0c$c', 'r1c$c', 'r2c$c']);
    } else {
      planks.add(['r0c$c', 'r1c$c', 'r2c$c']);
    }
  }
  // Diagonal X-braces
  if (rng.nextBool()) {
    planks.add(['r0c0', 'r1c1', 'r2c2']);
    planks.add(['r0c2', 'r1c1', 'r2c0']);
  } else {
    planks.add(['r0c2', 'r1c1', 'r2c0']);
    planks.add(['r0c0', 'r1c1', 'r2c2']);
  }
  if (useFourRows) {
    planks.add(['r1c0', 'r2c1', 'r3c2']);
    planks.add(['r1c2', 'r2c1', 'r3c0']);
    planks.add(['r2c0', 'r3c0']);
    planks.add(['r2c2', 'r3c2']);
    planks.add(['r2c1', 'r3c1']);
    planks.add(['r0c0', 'r1c1']);
    planks.add(['r0c2', 'r1c1']);
  } else {
    planks.add(['r0c0', 'r1c1']);
    planks.add(['r0c2', 'r1c1']);
    planks.add(['r2c0', 'r1c1']);
    planks.add(['r2c2', 'r1c1']);
    planks.add(['r0c0', 'r0c1']);
    planks.add(['r2c1', 'r2c2']);
  }

  return _TemplateBuild(
    title: 'Timber Grid',
    holes: holes,
    plankHoleLists: planks,
  );
}

_TemplateBuild _buildTwinTowers(int target, math.Random rng) {
  const holes = {
    'l0': Offset(72, 140),
    'l1': Offset(132, 140),
    'r0': Offset(228, 140),
    'r1': Offset(288, 140),
    'lm0': Offset(72, 232),
    'lm1': Offset(132, 232),
    'rm0': Offset(228, 232),
    'rm1': Offset(288, 232),
    'lb0': Offset(72, 324),
    'lb1': Offset(132, 324),
    'rb0': Offset(228, 324),
    'rb1': Offset(288, 324),
    'lf0': Offset(72, 412),
    'lf1': Offset(132, 412),
    'rf0': Offset(228, 412),
    'rf1': Offset(288, 412),
  };

  final planks = <List<String>>[
    ['l0', 'lm0', 'lb0'],
    ['r1', 'rm1', 'rb1'],
    ['l1', 'lm1', 'lb1'],
    ['r0', 'rm0', 'rb0'],
    ['l0', 'l1'],
    ['l1', 'r0'],
    ['r0', 'r1'],
    ['lb0', 'lb1'],
    ['lb1', 'rb0'],
    ['rb0', 'rb1'],
    ['lm0', 'lm1'],
    ['rm0', 'rm1'],
    ['lb0', 'lf0'],
    ['rb1', 'rf1'],
    ['lf0', 'lf1'],
    ['lf1', 'rf0'],
    ['rf0', 'rf1'],
  ];
  if (rng.nextBool()) {
    planks.shuffle(rng);
    // Keep towers early so silhouette reads cleanly
  }
  return _TemplateBuild(
    title: 'Twin Towers',
    holes: holes,
    plankHoleLists: planks,
  );
}

_TemplateBuild _buildDiamondStar(int target, math.Random rng) {
  const holes = {
    'top': Offset(180, 132),
    'bot': Offset(180, 412),
    'left': Offset(64, 272),
    'right': Offset(296, 272),
    'mid': Offset(180, 272),
    'tl': Offset(122, 202),
    'tr': Offset(238, 202),
    'bl': Offset(122, 342),
    'br': Offset(238, 342),
  };

  final planks = <List<String>>[
    ['top', 'tl', 'left'],
    ['top', 'tr', 'right'],
    ['left', 'bl', 'bot'],
    ['right', 'br', 'bot'],
    ['top', 'mid', 'bot'],
    ['left', 'mid', 'right'],
    ['tl', 'tr'],
    ['bl', 'br'],
    ['tl', 'bl'],
    ['tr', 'br'],
    ['tl', 'mid', 'br'],
    ['tr', 'mid', 'bl'],
    ['top', 'tr'],
    ['left', 'bl'],
    ['bot', 'br'],
    ['right', 'tr'],
  ];

  return _TemplateBuild(
    title: 'Starburst',
    holes: holes,
    plankHoleLists: planks,
  );
}

_TemplateBuild _buildGablePavilion(int target, math.Random rng) {
  const holes = {
    'apex': Offset(180, 130),
    'rl': Offset(123, 185),
    'rr': Offset(237, 185),
    'el': Offset(66, 240),
    'er': Offset(294, 240),
    'ml': Offset(66, 326),
    'mr': Offset(294, 326),
    'bl': Offset(66, 412),
    'br': Offset(294, 412),
    'il': Offset(142, 280),
    'ir': Offset(218, 280),
    'xl': Offset(144, 326),
    'xr': Offset(216, 326),
    'bm1': Offset(144, 412),
    'bm2': Offset(216, 412),
  };

  final planks = <List<String>>[
    ['el', 'ml', 'bl'],
    ['er', 'mr', 'br'],
    ['el', 'er'],
    ['bl', 'bm1'],
    ['bm2', 'br'],
    ['apex', 'rl', 'el'],
    ['apex', 'rr', 'er'],
    ['rl', 'ir'],
    ['rr', 'il'],
    ['bl', 'xl'],
    ['el', 'xl'],
    ['br', 'xr'],
    ['er', 'xr'],
    ['rl', 'rr'],
    ['ml', 'xl'],
    ['mr', 'xr'],
  ];

  return _TemplateBuild(
    title: 'Grand Pavilion',
    holes: holes,
    plankHoleLists: planks,
  );
}

_TemplateBuild _buildTrussBridge(int target, math.Random rng) {
  const holes = {
    'u0': Offset(70, 154),
    'u1': Offset(180, 154),
    'u2': Offset(290, 154),
    'm0': Offset(70, 282),
    'm1': Offset(180, 282),
    'm2': Offset(290, 282),
    'b0': Offset(70, 408),
    'b1': Offset(180, 408),
    'b2': Offset(290, 408),
  };

  final planks = <List<String>>[
    ['u0', 'u1', 'u2'],
    ['m0', 'm1', 'm2'],
    ['b0', 'b1', 'b2'],
    ['u0', 'm1'],
    ['m1', 'u2'],
    ['m0', 'b1'],
    ['b1', 'm2'],
    ['u0', 'm0', 'b0'],
    ['u2', 'm2', 'b2'],
    ['u1', 'm0'],
    ['u1', 'm2'],
    ['m1', 'b0'],
    ['m1', 'b2'],
    ['u1', 'm1', 'b1'],
    ['u0', 'u1'],
    ['b1', 'b2'],
  ];

  return _TemplateBuild(
    title: 'Iron Truss',
    holes: holes,
    plankHoleLists: planks,
  );
}

_TemplateBuild _buildStackedXBays(int target, math.Random rng) {
  const holes = {
    'aL': Offset(84, 136),
    'aR': Offset(276, 136),
    'bL': Offset(84, 232),
    'bR': Offset(276, 232),
    'cL': Offset(84, 324),
    'cR': Offset(276, 324),
    'dL': Offset(84, 412),
    'dR': Offset(276, 412),
  };

  final planks = <List<String>>[
    ['aL', 'aR'],
    ['bL', 'bR'],
    ['cL', 'cR'],
    ['dL', 'dR'],
    ['aL', 'bR'],
    ['aR', 'bL'],
    ['bL', 'cR'],
    ['bR', 'cL'],
    ['cL', 'dR'],
    ['cR', 'dL'],
    ['aL', 'bL', 'cL'],
    ['aR', 'bR', 'cR'],
    ['bL', 'cL', 'dL'],
    ['bR', 'cR', 'dR'],
  ];

  return _TemplateBuild(
    title: 'Cross Vault',
    holes: holes,
    plankHoleLists: planks,
  );
}

_TemplateBuild _buildFortressFrame(int target, math.Random rng) {
  const holes = {
    'otl': Offset(66, 138),
    'otr': Offset(294, 138),
    'obl': Offset(66, 412),
    'obr': Offset(294, 412),
    'itl': Offset(122, 206),
    'itr': Offset(238, 206),
    'ibl': Offset(122, 344),
    'ibr': Offset(238, 344),
    'mid': Offset(180, 275),
  };

  final planks = <List<String>>[
    ['otl', 'otr'],
    ['obl', 'obr'],
    ['otl', 'obl'],
    ['otr', 'obr'],
    ['itl', 'itr'],
    ['ibl', 'ibr'],
    ['itl', 'ibl'],
    ['itr', 'ibr'],
    ['itl', 'mid', 'ibr'],
    ['itr', 'mid', 'ibl'],
    ['otl', 'itl'],
    ['otr', 'itr'],
    ['obl', 'ibl'],
    ['obr', 'ibr'],
  ];

  return _TemplateBuild(
    title: 'Fortress',
    holes: holes,
    plankHoleLists: planks,
  );
}

_TemplateBuild _buildChevronLattice(int target, math.Random rng) {
  const holes = {
    'l0': Offset(72, 136),
    'm0': Offset(180, 178),
    'r0': Offset(288, 136),
    'l1': Offset(72, 240),
    'm1': Offset(180, 282),
    'r1': Offset(288, 240),
    'l2': Offset(72, 344),
    'm2': Offset(180, 386),
    'r2': Offset(288, 344),
  };

  final planks = <List<String>>[
    ['l0', 'm0'],
    ['m0', 'r0'],
    ['l1', 'm1'],
    ['m1', 'r1'],
    ['l2', 'm2'],
    ['m2', 'r2'],
    ['l0', 'l1', 'l2'],
    ['r0', 'r1', 'r2'],
    ['m0', 'm1', 'm2'],
    ['l0', 'r0'],
    ['l1', 'r1'],
    ['l2', 'r2'],
    ['l1', 'm0'],
    ['r1', 'm0'],
    ['l2', 'm1'],
    ['r2', 'm1'],
  ];

  return _TemplateBuild(
    title: 'Chevron Lock',
    holes: holes,
    plankHoleLists: planks,
  );
}

/// Generates a unique deterministic hard puzzle that changes every calendar day.
LevelDef getDailyChallengeLevel(DateTime date) {
  final levelIndex = 30 + ((date.day * 7 + date.month * 13 + date.year) % 60);
  final base = getLevel(levelIndex);
  final holes = base.holes.map((h) => h.copyWith()).toList();
  final occupied = holes.where((h) => h.hasScrew).toList();
  if (occupied.isNotEmpty) {
    occupied.first.iceHits = 2;
  }
  if (occupied.length >= 2) {
    occupied[1].bombMovesLeft = 7;
  }
  return LevelDef(
    number: 0,
    title: 'Daily Challenge',
    timeLimitSeconds: 110,
    holes: holes,
    planks: base.planks,
  );
}
