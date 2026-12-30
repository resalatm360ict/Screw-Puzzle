import 'dart:ui';

/// Every World contains exactly 15 levels (15 x 3 = 45 max stars per world).
const int kLevelsPerWorld = 15;
const int kMaxStarsPerWorld = kLevelsPerWorld * 3;

/// Visual theme and level range for a single world in the infinite progression.
class WorldDef {
  final int number;
  final String name;
  final Color skyTop;
  final Color skyBottom;
  final Color hillBack;
  final Color hillMid;
  final Color hillFront;
  final Color pathColor;
  final Color accent;

  const WorldDef({
    required this.number,
    required this.name,
    required this.skyTop,
    required this.skyBottom,
    required this.hillBack,
    required this.hillMid,
    required this.hillFront,
    required this.pathColor,
    required this.accent,
  });

  int get startLevel => (number - 1) * kLevelsPerWorld + 1;
  int get endLevel => number * kLevelsPerWorld;
}

/// Returns the 1-indexed world number containing [levelNumber].
int worldNumberForLevel(int levelNumber) {
  final safe = levelNumber < 1 ? 1 : levelNumber;
  return ((safe - 1) ~/ kLevelsPerWorld) + 1;
}

const List<_WorldTheme> _themes = [
  _WorldTheme(
    name: 'SUNNY MEADOWS',
    skyTop: Color(0xFF6AB4E8),
    skyBottom: Color(0xFFD9F1FF),
    hillBack: Color(0xFF7FA8B8),
    hillMid: Color(0xFF69A85F),
    hillFront: Color(0xFF538E43),
    pathColor: Color(0xFFD1AE7C),
    accent: Color(0xFF7CB342),
  ),
  _WorldTheme(
    name: 'WHISPERING WOODS',
    skyTop: Color(0xFF5B99B8),
    skyBottom: Color(0xFFCDE9DE),
    hillBack: Color(0xFF5D847B),
    hillMid: Color(0xFF477E5C),
    hillFront: Color(0xFF346244),
    pathColor: Color(0xFFC4A173),
    accent: Color(0xFF43A047),
  ),
  _WorldTheme(
    name: 'GOLDEN CANYON',
    skyTop: Color(0xFFF1A661),
    skyBottom: Color(0xFFFFE5B4),
    hillBack: Color(0xFFC98055),
    hillMid: Color(0xFFB36339),
    hillFront: Color(0xFF8C4A27),
    pathColor: Color(0xFFE5C494),
    accent: Color(0xFFFB8C00),
  ),
  _WorldTheme(
    name: 'CRYSTAL PEAKS',
    skyTop: Color(0xFF5C86D6),
    skyBottom: Color(0xFFD8E9FF),
    hillBack: Color(0xFF8FA7C7),
    hillMid: Color(0xFF6B8CB0),
    hillFront: Color(0xFF4F7296),
    pathColor: Color(0xFFDAE4EE),
    accent: Color(0xFF29B6F6),
  ),
  _WorldTheme(
    name: 'TWILIGHT FORTRESS',
    skyTop: Color(0xFF5E4E8E),
    skyBottom: Color(0xFFC9A6D4),
    hillBack: Color(0xFF6C5B85),
    hillMid: Color(0xFF554770),
    hillFront: Color(0xFF3E3354),
    pathColor: Color(0xFFB5A2B8),
    accent: Color(0xFFAB47BC),
  ),
  _WorldTheme(
    name: 'EMERALD VALLEY',
    skyTop: Color(0xFF59B8A8),
    skyBottom: Color(0xFFD3F7EE),
    hillBack: Color(0xFF5E998E),
    hillMid: Color(0xFF499E7F),
    hillFront: Color(0xFF357C61),
    pathColor: Color(0xFFDCC395),
    accent: Color(0xFF26A69A),
  ),
  _WorldTheme(
    name: 'AUTUMN GROVE',
    skyTop: Color(0xFF7FA2C7),
    skyBottom: Color(0xFFF6DFBA),
    hillBack: Color(0xFFA67B65),
    hillMid: Color(0xFFC77C3E),
    hillFront: Color(0xFF9C5528),
    pathColor: Color(0xFFDEC192),
    accent: Color(0xFFE65100),
  ),
  _WorldTheme(
    name: 'STARLIGHT CITADEL',
    skyTop: Color(0xFF2E3B6E),
    skyBottom: Color(0xFF7C8EC4),
    hillBack: Color(0xFF4A5A8C),
    hillMid: Color(0xFF384673),
    hillFront: Color(0xFF293457),
    pathColor: Color(0xFF9AA7C7),
    accent: Color(0xFFFFCA28),
  ),
];

/// Returns the [WorldDef] for any 1-indexed [worldNumber] (infinite cycling).
WorldDef getWorld(int worldNumber) {
  final safe = worldNumber < 1 ? 1 : worldNumber;
  final theme = _themes[(safe - 1) % _themes.length];
  return WorldDef(
    number: safe,
    name: theme.name,
    skyTop: theme.skyTop,
    skyBottom: theme.skyBottom,
    hillBack: theme.hillBack,
    hillMid: theme.hillMid,
    hillFront: theme.hillFront,
    pathColor: theme.pathColor,
    accent: theme.accent,
  );
}

class _WorldTheme {
  final String name;
  final Color skyTop;
  final Color skyBottom;
  final Color hillBack;
  final Color hillMid;
  final Color hillFront;
  final Color pathColor;
  final Color accent;

  const _WorldTheme({
    required this.name,
    required this.skyTop,
    required this.skyBottom,
    required this.hillBack,
    required this.hillMid,
    required this.hillFront,
    required this.pathColor,
    required this.accent,
  });
}
