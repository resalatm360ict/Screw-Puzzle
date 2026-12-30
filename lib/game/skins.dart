import 'dart:ui';

/// Purchasable visual theme for the wooden backing board.
class BoardSkin {
  final String id;
  final String name;
  final int gemCost;
  final Color gradStart;
  final Color gradMid;
  final Color gradEnd;
  final Color grainDark;
  final Color grainLight;
  final Color border;

  const BoardSkin({
    required this.id,
    required this.name,
    required this.gemCost,
    required this.gradStart,
    required this.gradMid,
    required this.gradEnd,
    required this.grainDark,
    required this.grainLight,
    required this.border,
  });
}

/// Purchasable metallic finish for Phillips-head screws.
class ScrewSkin {
  final String id;
  final String name;
  final int gemCost;
  final Color capLight;
  final Color capMid;
  final Color capDark;
  final Color rim;
  final Color slot;

  const ScrewSkin({
    required this.id,
    required this.name,
    required this.gemCost,
    required this.capLight,
    required this.capMid,
    required this.capDark,
    required this.rim,
    required this.slot,
  });
}

const List<BoardSkin> kBoardSkins = [
  BoardSkin(
    id: 'classic',
    name: 'Classic Oak',
    gemCost: 0,
    gradStart: Color(0xFFF0C67E),
    gradMid: Color(0xFFE7B668),
    gradEnd: Color(0xFFDAA24F),
    grainDark: Color(0x18B2742B),
    grainLight: Color(0x12FFF2CC),
    border: Color(0xFF6B4423),
  ),
  BoardSkin(
    id: 'walnut',
    name: 'Dark Walnut',
    gemCost: 5,
    gradStart: Color(0xFF8C6245),
    gradMid: Color(0xFF704B33),
    gradEnd: Color(0xFF563724),
    grainDark: Color(0x28291409),
    grainLight: Color(0x18C49B7B),
    border: Color(0xFF2D190D),
  ),
  BoardSkin(
    id: 'bamboo',
    name: 'Zen Bamboo',
    gemCost: 8,
    gradStart: Color(0xFFDDE3A6),
    gradMid: Color(0xFFC5CE84),
    gradEnd: Color(0xFFACB668),
    grainDark: Color(0x22687334),
    grainLight: Color(0x20F8FBE0),
    border: Color(0xFF55602B),
  ),
  BoardSkin(
    id: 'marble',
    name: 'Royal Marble',
    gemCost: 12,
    gradStart: Color(0xFFEAF0F5),
    gradMid: Color(0xFFD4DEE8),
    gradEnd: Color(0xFFBECBD8),
    grainDark: Color(0x1F5E7287),
    grainLight: Color(0x30FFFFFF),
    border: Color(0xFF4F6070),
  ),
];

const List<ScrewSkin> kScrewSkins = [
  ScrewSkin(
    id: 'steel',
    name: 'Brushed Steel',
    gemCost: 0,
    capLight: Color(0xFFF6F8FA),
    capMid: Color(0xFFC0C7CE),
    capDark: Color(0xFF7E8791),
    rim: Color(0xFF424A52),
    slot: Color(0xFF3E454D),
  ),
  ScrewSkin(
    id: 'gold',
    name: '24K Gold',
    gemCost: 6,
    capLight: Color(0xFFFFF59D),
    capMid: Color(0xFFFFC107),
    capDark: Color(0xFFC77800),
    rim: Color(0xFF6B4100),
    slot: Color(0xFF5A3400),
  ),
  ScrewSkin(
    id: 'copper',
    name: 'Vintage Copper',
    gemCost: 8,
    capLight: Color(0xFFFFCCBC),
    capMid: Color(0xFFD87A56),
    capDark: Color(0xFF9C4728),
    rim: Color(0xFF4F1F0F),
    slot: Color(0xFF42180A),
  ),
  ScrewSkin(
    id: 'neon',
    name: 'Cyber Neon',
    gemCost: 12,
    capLight: Color(0xFFE0F7FA),
    capMid: Color(0xFF26C6DA),
    capDark: Color(0xFF00838F),
    rim: Color(0xFF004D56),
    slot: Color(0xFF00333A),
  ),
];

BoardSkin boardSkinById(String id) {
  for (final s in kBoardSkins) {
    if (s.id == id) return s;
  }
  return kBoardSkins.first;
}

ScrewSkin screwSkinById(String id) {
  for (final s in kScrewSkins) {
    if (s.id == id) return s;
  }
  return kScrewSkins.first;
}
