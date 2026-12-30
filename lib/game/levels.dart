import 'dart:ui';

import '../models/game_models.dart';

/// Helper to build a level cleanly from a hole coordinate map.
LevelDef _buildLevel({
  required int number,
  required String title,
  required int timeLimitSeconds,
  required Map<String, Offset> holeCoords,
  required Set<String> emptyHoleIds,
  required List<PlankDef> planks,
}) {
  final holes = holeCoords.entries.map((e) {
    return BoardHole(
      id: e.key,
      pos: e.value,
      hasScrew: !emptyHoleIds.contains(e.key),
    );
  }).toList();

  return LevelDef(
    number: number,
    title: title,
    timeLimitSeconds: timeLimitSeconds,
    holes: holes,
    planks: planks,
  );
}

/// All 10 handcrafted solvable levels in virtual board space (360 x 480).
final List<LevelDef> kLevels = [
  _level1(),
  _level2(),
  _level3(),
  _level4(),
  _level5(),
  _level6(),
  _level7(),
  _level8(),
  _level9(),
  _level10House(),
];

LevelDef _level1() {
  const holes = {
    't1': Offset(108, 62),
    't2': Offset(180, 62),
    't3': Offset(252, 62),
    'a1': Offset(96, 210),
    'a2': Offset(264, 210),
    'b1': Offset(96, 300),
    'b2': Offset(264, 300),
  };
  return _buildLevel(
    number: 1,
    title: 'First Unscrew',
    timeLimitSeconds: 60,
    holeCoords: holes,
    emptyHoleIds: {'t1', 't2', 't3'},
    planks: [
      PlankDef.fromHoles(
        id: 'p1',
        holeIds: ['a1', 'a2'],
        holePositions: holes,
        layer: 1,
        woodStyle: WoodStyle.honey,
        width: 36,
      ),
      PlankDef.fromHoles(
        id: 'p2',
        holeIds: ['b1', 'b2'],
        holePositions: holes,
        layer: 2,
        woodStyle: WoodStyle.oak,
        width: 36,
      ),
    ],
  );
}

LevelDef _level2() {
  const holes = {
    't1': Offset(108, 58),
    't2': Offset(180, 58),
    't3': Offset(252, 58),
    'a1': Offset(110, 175),
    'a2': Offset(250, 175),
    'b1': Offset(180, 175),
    'b2': Offset(180, 325),
    'c1': Offset(100, 355),
    'c2': Offset(260, 355),
  };
  return _buildLevel(
    number: 2,
    title: 'The Pendulum',
    timeLimitSeconds: 60,
    holeCoords: holes,
    emptyHoleIds: {'t1', 't2', 't3'},
    planks: [
      PlankDef.fromHoles(
        id: 'p1',
        holeIds: ['a1', 'b1', 'a2'],
        holePositions: holes,
        layer: 1,
        woodStyle: WoodStyle.cedar,
        width: 34,
      ),
      PlankDef.fromHoles(
        id: 'p2',
        holeIds: ['c1', 'c2'],
        holePositions: holes,
        layer: 1,
        woodStyle: WoodStyle.oak,
        width: 34,
      ),
      PlankDef.fromHoles(
        id: 'p3',
        holeIds: ['b1', 'b2'],
        holePositions: holes,
        layer: 2,
        woodStyle: WoodStyle.honey,
        width: 34,
      ),
    ],
  );
}

LevelDef _level3() {
  const holes = {
    't1': Offset(108, 56),
    't2': Offset(180, 56),
    't3': Offset(252, 56),
    'r1c1': Offset(96, 170),
    'r1c2': Offset(264, 170),
    'r2c1': Offset(96, 330),
    'r2c2': Offset(264, 330),
    'mid': Offset(180, 250),
  };
  return _buildLevel(
    number: 3,
    title: 'Crossed Beams',
    timeLimitSeconds: 75,
    holeCoords: holes,
    emptyHoleIds: {'t1', 't2', 't3'},
    planks: [
      PlankDef.fromHoles(
        id: 'top',
        holeIds: ['r1c1', 'r1c2'],
        holePositions: holes,
        layer: 1,
        woodStyle: WoodStyle.oak,
        width: 32,
      ),
      PlankDef.fromHoles(
        id: 'bot',
        holeIds: ['r2c1', 'r2c2'],
        holePositions: holes,
        layer: 1,
        woodStyle: WoodStyle.oak,
        width: 32,
      ),
      PlankDef.fromHoles(
        id: 'x1',
        holeIds: ['r1c1', 'mid', 'r2c2'],
        holePositions: holes,
        layer: 2,
        woodStyle: WoodStyle.honey,
        width: 34,
      ),
      PlankDef.fromHoles(
        id: 'x2',
        holeIds: ['r1c2', 'mid', 'r2c1'],
        holePositions: holes,
        layer: 3,
        woodStyle: WoodStyle.mahogany,
        width: 34,
      ),
    ],
  );
}

LevelDef _level4() {
  const holes = {
    't1': Offset(108, 56),
    't2': Offset(180, 56),
    't3': Offset(252, 56),
    'tl': Offset(90, 155),
    'tr': Offset(270, 155),
    'bl': Offset(90, 355),
    'br': Offset(270, 355),
    'mid': Offset(180, 255),
  };
  return _buildLevel(
    number: 4,
    title: 'Timber Frame',
    timeLimitSeconds: 75,
    holeCoords: holes,
    emptyHoleIds: {'t1', 't2', 't3'},
    planks: [
      PlankDef.fromHoles(
        id: 'left',
        holeIds: ['tl', 'bl'],
        holePositions: holes,
        layer: 1,
        woodStyle: WoodStyle.mahogany,
        width: 32,
      ),
      PlankDef.fromHoles(
        id: 'right',
        holeIds: ['tr', 'br'],
        holePositions: holes,
        layer: 1,
        woodStyle: WoodStyle.mahogany,
        width: 32,
      ),
      PlankDef.fromHoles(
        id: 'top',
        holeIds: ['tl', 'tr'],
        holePositions: holes,
        layer: 2,
        woodStyle: WoodStyle.cedar,
        width: 32,
      ),
      PlankDef.fromHoles(
        id: 'bot',
        holeIds: ['bl', 'br'],
        holePositions: holes,
        layer: 2,
        woodStyle: WoodStyle.cedar,
        width: 32,
      ),
      PlankDef.fromHoles(
        id: 'd1',
        holeIds: ['tl', 'mid', 'br'],
        holePositions: holes,
        layer: 3,
        woodStyle: WoodStyle.honey,
        width: 32,
      ),
      PlankDef.fromHoles(
        id: 'd2',
        holeIds: ['tr', 'mid', 'bl'],
        holePositions: holes,
        layer: 4,
        woodStyle: WoodStyle.oak,
        width: 32,
      ),
    ],
  );
}

LevelDef _level5() {
  const holes = {
    't1': Offset(108, 56),
    't2': Offset(180, 56),
    't3': Offset(252, 56),
    'top': Offset(180, 140),
    'left': Offset(82, 260),
    'right': Offset(278, 260),
    'bot': Offset(180, 380),
    'mid': Offset(180, 260),
  };
  return _buildLevel(
    number: 5,
    title: 'Diamond Lock',
    timeLimitSeconds: 90,
    holeCoords: holes,
    emptyHoleIds: {'t1', 't2', 't3'},
    planks: [
      PlankDef.fromHoles(
        id: 'e1',
        holeIds: ['top', 'left'],
        holePositions: holes,
        layer: 1,
        woodStyle: WoodStyle.mahogany,
        width: 32,
      ),
      PlankDef.fromHoles(
        id: 'e2',
        holeIds: ['top', 'right'],
        holePositions: holes,
        layer: 1,
        woodStyle: WoodStyle.mahogany,
        width: 32,
      ),
      PlankDef.fromHoles(
        id: 'e3',
        holeIds: ['left', 'bot'],
        holePositions: holes,
        layer: 2,
        woodStyle: WoodStyle.cedar,
        width: 32,
      ),
      PlankDef.fromHoles(
        id: 'e4',
        holeIds: ['right', 'bot'],
        holePositions: holes,
        layer: 2,
        woodStyle: WoodStyle.cedar,
        width: 32,
      ),
      PlankDef.fromHoles(
        id: 'vbar',
        holeIds: ['top', 'mid', 'bot'],
        holePositions: holes,
        layer: 3,
        woodStyle: WoodStyle.honey,
        width: 34,
      ),
      PlankDef.fromHoles(
        id: 'hbar',
        holeIds: ['left', 'mid', 'right'],
        holePositions: holes,
        layer: 4,
        woodStyle: WoodStyle.oak,
        width: 32,
      ),
    ],
  );
}

LevelDef _level6() {
  const holes = {
    't1': Offset(108, 56),
    't2': Offset(180, 56),
    't3': Offset(252, 56),
    'topL': Offset(120, 175),
    'topR': Offset(240, 175),
    'botL': Offset(70, 325),
    'botM': Offset(180, 325),
    'botR': Offset(290, 325),
  };
  return _buildLevel(
    number: 6,
    title: 'Bridge Truss',
    timeLimitSeconds: 90,
    holeCoords: holes,
    emptyHoleIds: {'t1', 't2', 't3'},
    planks: [
      PlankDef.fromHoles(
        id: 'base',
        holeIds: ['botL', 'botM', 'botR'],
        holePositions: holes,
        layer: 1,
        woodStyle: WoodStyle.oak,
        width: 32,
      ),
      PlankDef.fromHoles(
        id: 'top',
        holeIds: ['topL', 'topR'],
        holePositions: holes,
        layer: 1,
        woodStyle: WoodStyle.cedar,
        width: 32,
      ),
      PlankDef.fromHoles(
        id: 's1',
        holeIds: ['botL', 'topL'],
        holePositions: holes,
        layer: 2,
        woodStyle: WoodStyle.mahogany,
        width: 30,
      ),
      PlankDef.fromHoles(
        id: 's2',
        holeIds: ['topL', 'botM'],
        holePositions: holes,
        layer: 3,
        woodStyle: WoodStyle.honey,
        width: 30,
      ),
      PlankDef.fromHoles(
        id: 's3',
        holeIds: ['botM', 'topR'],
        holePositions: holes,
        layer: 3,
        woodStyle: WoodStyle.honey,
        width: 30,
      ),
      PlankDef.fromHoles(
        id: 's4',
        holeIds: ['topR', 'botR'],
        holePositions: holes,
        layer: 2,
        woodStyle: WoodStyle.mahogany,
        width: 30,
      ),
    ],
  );
}

LevelDef _level7() {
  const holes = {
    't1': Offset(108, 54),
    't2': Offset(180, 54),
    't3': Offset(252, 54),
    'l1': Offset(108, 150),
    'l2': Offset(108, 260),
    'l3': Offset(108, 370),
    'r1': Offset(252, 150),
    'r2': Offset(252, 260),
    'r3': Offset(252, 370),
  };
  return _buildLevel(
    number: 7,
    title: 'The Ladder',
    timeLimitSeconds: 90,
    holeCoords: holes,
    emptyHoleIds: {'t1', 't2', 't3'},
    planks: [
      PlankDef.fromHoles(
        id: 'railL',
        holeIds: ['l1', 'l2', 'l3'],
        holePositions: holes,
        layer: 1,
        woodStyle: WoodStyle.mahogany,
        width: 32,
      ),
      PlankDef.fromHoles(
        id: 'railR',
        holeIds: ['r1', 'r2', 'r3'],
        holePositions: holes,
        layer: 1,
        woodStyle: WoodStyle.mahogany,
        width: 32,
      ),
      PlankDef.fromHoles(
        id: 'rung1',
        holeIds: ['l1', 'r1'],
        holePositions: holes,
        layer: 2,
        woodStyle: WoodStyle.cedar,
        width: 30,
      ),
      PlankDef.fromHoles(
        id: 'rung2',
        holeIds: ['l2', 'r2'],
        holePositions: holes,
        layer: 2,
        woodStyle: WoodStyle.cedar,
        width: 30,
      ),
      PlankDef.fromHoles(
        id: 'rung3',
        holeIds: ['l3', 'r3'],
        holePositions: holes,
        layer: 2,
        woodStyle: WoodStyle.cedar,
        width: 30,
      ),
      PlankDef.fromHoles(
        id: 'diag',
        holeIds: ['l1', 'r3'],
        holePositions: holes,
        layer: 3,
        woodStyle: WoodStyle.honey,
        width: 32,
      ),
    ],
  );
}

LevelDef _level8() {
  const holes = {
    't1': Offset(108, 54),
    't2': Offset(180, 54),
    't3': Offset(252, 54),
    'aL': Offset(96, 130),
    'aR': Offset(264, 130),
    'bL': Offset(96, 260),
    'bR': Offset(264, 260),
    'cL': Offset(96, 390),
    'cR': Offset(264, 390),
  };
  return _buildLevel(
    number: 8,
    title: 'Double X',
    timeLimitSeconds: 100,
    holeCoords: holes,
    emptyHoleIds: {'t1', 't2', 't3'},
    planks: [
      PlankDef.fromHoles(
        id: 'h1',
        holeIds: ['aL', 'aR'],
        holePositions: holes,
        layer: 1,
        woodStyle: WoodStyle.oak,
        width: 30,
      ),
      PlankDef.fromHoles(
        id: 'h2',
        holeIds: ['bL', 'bR'],
        holePositions: holes,
        layer: 1,
        woodStyle: WoodStyle.oak,
        width: 30,
      ),
      PlankDef.fromHoles(
        id: 'h3',
        holeIds: ['cL', 'cR'],
        holePositions: holes,
        layer: 1,
        woodStyle: WoodStyle.oak,
        width: 30,
      ),
      PlankDef.fromHoles(
        id: 'x1a',
        holeIds: ['aL', 'bR'],
        holePositions: holes,
        layer: 2,
        woodStyle: WoodStyle.honey,
        width: 30,
      ),
      PlankDef.fromHoles(
        id: 'x1b',
        holeIds: ['aR', 'bL'],
        holePositions: holes,
        layer: 3,
        woodStyle: WoodStyle.mahogany,
        width: 30,
      ),
      PlankDef.fromHoles(
        id: 'x2a',
        holeIds: ['bL', 'cR'],
        holePositions: holes,
        layer: 2,
        woodStyle: WoodStyle.cedar,
        width: 30,
      ),
      PlankDef.fromHoles(
        id: 'x2b',
        holeIds: ['bR', 'cL'],
        holePositions: holes,
        layer: 3,
        woodStyle: WoodStyle.honey,
        width: 30,
      ),
    ],
  );
}

LevelDef _level9() {
  const holes = {
    't1': Offset(108, 54),
    't2': Offset(180, 54),
    't3': Offset(252, 54),
    'r1c1': Offset(84, 150),
    'r1c2': Offset(180, 150),
    'r1c3': Offset(276, 150),
    'r2c1': Offset(84, 265),
    'r2c2': Offset(180, 265),
    'r2c3': Offset(276, 265),
    'r3c1': Offset(84, 380),
    'r3c2': Offset(180, 380),
    'r3c3': Offset(276, 380),
  };
  return _buildLevel(
    number: 9,
    title: 'Fortress Grid',
    timeLimitSeconds: 110,
    holeCoords: holes,
    emptyHoleIds: {'t1', 't2', 't3'},
    planks: [
      PlankDef.fromHoles(
        id: 'row1',
        holeIds: ['r1c1', 'r1c2', 'r1c3'],
        holePositions: holes,
        layer: 1,
        woodStyle: WoodStyle.cedar,
        width: 30,
      ),
      PlankDef.fromHoles(
        id: 'row2',
        holeIds: ['r2c1', 'r2c2', 'r2c3'],
        holePositions: holes,
        layer: 1,
        woodStyle: WoodStyle.cedar,
        width: 30,
      ),
      PlankDef.fromHoles(
        id: 'row3',
        holeIds: ['r3c1', 'r3c2', 'r3c3'],
        holePositions: holes,
        layer: 1,
        woodStyle: WoodStyle.cedar,
        width: 30,
      ),
      PlankDef.fromHoles(
        id: 'col1',
        holeIds: ['r1c1', 'r2c1', 'r3c1'],
        holePositions: holes,
        layer: 2,
        woodStyle: WoodStyle.mahogany,
        width: 30,
      ),
      PlankDef.fromHoles(
        id: 'col2',
        holeIds: ['r1c2', 'r2c2', 'r3c2'],
        holePositions: holes,
        layer: 2,
        woodStyle: WoodStyle.oak,
        width: 30,
      ),
      PlankDef.fromHoles(
        id: 'col3',
        holeIds: ['r1c3', 'r2c3', 'r3c3'],
        holePositions: holes,
        layer: 2,
        woodStyle: WoodStyle.mahogany,
        width: 30,
      ),
      PlankDef.fromHoles(
        id: 'lock1',
        holeIds: ['r1c1', 'r2c2', 'r3c3'],
        holePositions: holes,
        layer: 3,
        woodStyle: WoodStyle.honey,
        width: 30,
      ),
    ],
  );
}

/// Level 10: Inspired directly by the user's reference screenshot ("The House").
LevelDef _level10House() {
  const holes = {
    // 3 empty top holes matching the reference screenshot
    't1': Offset(108, 52),
    't2': Offset(180, 52),
    't3': Offset(252, 52),
    // Roof peak & inner diagonals
    'apex': Offset(180, 128),
    'rl': Offset(132, 174),
    'rr': Offset(228, 174),
    // Eaves & lower body corners
    'el': Offset(64, 240),
    'er': Offset(296, 240),
    'ml': Offset(64, 326),
    'mr': Offset(296, 326),
    'bl': Offset(64, 412),
    'br': Offset(296, 412),
    // Inner roof diagonals (clear of beamTop at y=240)
    'il': Offset(142, 280),
    'ir': Offset(218, 280),
    // Lower X-brace center points
    'xl': Offset(144, 330),
    'xr': Offset(216, 330),
    // Bottom horizontal anchors
    'bm1': Offset(144, 412),
    'bm2': Offset(216, 412),
  };

  return _buildLevel(
    number: 10,
    title: 'The House',
    timeLimitSeconds: 120,
    holeCoords: holes,
    emptyHoleIds: {'t1', 't2', 't3'},
    planks: [
      // Back vertical posts
      PlankDef.fromHoles(
        id: 'postL',
        holeIds: ['el', 'ml', 'bl'],
        holePositions: holes,
        layer: 1,
        woodStyle: WoodStyle.oak,
        width: 30,
      ),
      PlankDef.fromHoles(
        id: 'postR',
        holeIds: ['er', 'mr', 'br'],
        holePositions: holes,
        layer: 1,
        woodStyle: WoodStyle.oak,
        width: 30,
      ),
      // Horizontal floor & eave beams
      PlankDef.fromHoles(
        id: 'beamTop',
        holeIds: ['el', 'er'],
        holePositions: holes,
        layer: 1,
        woodStyle: WoodStyle.cedar,
        width: 28,
      ),
      PlankDef.fromHoles(
        id: 'beamBotL',
        holeIds: ['bl', 'bm1'],
        holePositions: holes,
        layer: 2,
        woodStyle: WoodStyle.cedar,
        width: 28,
      ),
      PlankDef.fromHoles(
        id: 'beamBotR',
        holeIds: ['bm2', 'br'],
        holePositions: holes,
        layer: 2,
        woodStyle: WoodStyle.cedar,
        width: 28,
      ),
      // Mahogany peaked roof rafters
      PlankDef.fromHoles(
        id: 'roofL',
        holeIds: ['apex', 'rl', 'el'],
        holePositions: holes,
        layer: 3,
        woodStyle: WoodStyle.mahogany,
        width: 32,
      ),
      PlankDef.fromHoles(
        id: 'roofR',
        holeIds: ['apex', 'rr', 'er'],
        holePositions: holes,
        layer: 3,
        woodStyle: WoodStyle.mahogany,
        width: 32,
      ),
      // Crossing inner roof diagonals (oak)
      PlankDef.fromHoles(
        id: 'diagL',
        holeIds: ['rl', 'ir'],
        holePositions: holes,
        layer: 4,
        woodStyle: WoodStyle.oak,
        width: 32,
      ),
      PlankDef.fromHoles(
        id: 'diagR',
        holeIds: ['rr', 'il'],
        holePositions: holes,
        layer: 5,
        woodStyle: WoodStyle.oak,
        width: 32,
      ),
      // Bright honey lower X-braces (left & right)
      PlankDef.fromHoles(
        id: 'hxL1',
        holeIds: ['bl', 'xl'],
        holePositions: holes,
        layer: 6,
        woodStyle: WoodStyle.honey,
        width: 32,
      ),
      PlankDef.fromHoles(
        id: 'hxL2',
        holeIds: ['el', 'xl'],
        holePositions: holes,
        layer: 7,
        woodStyle: WoodStyle.honey,
        width: 32,
      ),
      PlankDef.fromHoles(
        id: 'hxR1',
        holeIds: ['br', 'xr'],
        holePositions: holes,
        layer: 6,
        woodStyle: WoodStyle.honey,
        width: 32,
      ),
      PlankDef.fromHoles(
        id: 'hxR2',
        holeIds: ['er', 'xr'],
        holePositions: holes,
        layer: 7,
        woodStyle: WoodStyle.honey,
        width: 32,
      ),
    ],
  );
}
