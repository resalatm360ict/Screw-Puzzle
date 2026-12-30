import 'package:shared_preferences/shared_preferences.dart';

import '../game/achievements.dart';
import '../game/skins.dart';
import '../game/worlds.dart';

/// Daily login reward schedule (Days 1 through 7).
const List<({int coins, int gems})> kDailyRewards = [
  (coins: 50, gems: 0),
  (coins: 75, gems: 0),
  (coins: 0, gems: 3),
  (coins: 100, gems: 0),
  (coins: 0, gems: 5),
  (coins: 150, gems: 0),
  (coins: 250, gems: 10),
];

/// Persists unlimited level progression, stars, coins, gems, chests, skins, and dailies.
class ProgressService {
  static const String _starsPrefix = 'level_stars_';
  static const String _highestUnlockedKey = 'highest_unlocked_level';
  static const String _currentLevelKey = 'current_level_number';
  static const String _coinsKey = 'player_coins';
  static const String _gemsKey = 'player_gems';
  static const String _hapticsKey = 'haptics_enabled';
  static const String _soundKey = 'sound_enabled';
  static const String _claimedMilestonesKey = 'claimed_milestones';
  static const String _claimedWorldChestsKey = 'claimed_world_chests';
  static const String _boardSkinsKey = 'unlocked_board_skins';
  static const String _screwSkinsKey = 'unlocked_screw_skins';
  static const String _selectedBoardSkinKey = 'selected_board_skin';
  static const String _selectedScrewSkinKey = 'selected_screw_skin';
  static const String _dailyStreakKey = 'daily_streak_day';
  static const String _lastDailyDateKey = 'last_daily_claim_date';
  static const String _planksDroppedKey = 'total_planks_dropped';
  static const String _screwsMovedKey = 'total_screws_moved';
  static const String _winStreakKey = 'current_win_streak';
  static const String _bestStreakKey = 'best_win_streak';
  static const String _dailyChalWinsKey = 'daily_challenges_won';
  static const String _lastDailyChalDateKey = 'last_daily_challenge_date';
  static const String _claimedAchievementsKey = 'claimed_achievements';

  final Map<int, int> _stars = {};
  final Set<int> claimedMilestones = {};
  final Set<int> claimedWorldChests = {};
  final Set<String> unlockedBoardSkins = {'classic'};
  final Set<String> unlockedScrewSkins = {'steel'};
  final Set<String> claimedAchievements = {};

  int highestUnlockedLevel = 1;
  int currentLevelNumber = 1;
  int coins = 150;
  int gems = 10;
  bool hapticsEnabled = true;
  bool soundEnabled = true;
  String selectedBoardSkin = 'classic';
  String selectedScrewSkin = 'steel';
  int dailyStreakDay = 0;
  String? lastDailyClaimDate;

  int totalPlanksDropped = 0;
  int totalScrewsMoved = 0;
  int currentWinStreak = 0;
  int bestWinStreak = 0;
  int dailyChallengesWon = 0;
  String? lastDailyChallengeDate;

  bool get canPlayDailyChallengeToday => lastDailyChallengeDate != _todayKey();

  int get claimableAchievementCount => kAchievements
      .where((a) => !claimedAchievements.contains(a.id) && a.current(this) >= a.target)
      .length;

  String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  bool get canClaimDailyReward => lastDailyClaimDate != _todayKey();

  int get nextDailyDay => (dailyStreakDay % 7) + 1;

  int get totalStars => _stars.values.fold(0, (a, b) => a + b);

  int get completedLevels => _stars.values.where((s) => s > 0).length;

  int get playerProfileLevel => (completedLevels ~/ 3) + 1;

  bool isUnlocked(int levelNumber) => levelNumber <= highestUnlockedLevel;

  int starsForLevel(int levelNumber) => _stars[levelNumber] ?? 0;

  int starsInWorld(int worldNumber) {
    final w = getWorld(worldNumber);
    var sum = 0;
    for (var l = w.startLevel; l <= w.endLevel; l++) {
      sum += starsForLevel(l);
    }
    return sum;
  }

  bool canClaimWorldChest(int worldNumber) =>
      !claimedWorldChests.contains(worldNumber) &&
      starsInWorld(worldNumber) >= 30;

  int get nextMilestoneLevel {
    var m = 10;
    while (claimedMilestones.contains(m)) {
      m += 10;
    }
    return m;
  }

  bool get canClaimMilestone =>
      highestUnlockedLevel > nextMilestoneLevel ||
      completedLevels >= nextMilestoneLevel;

  double get milestoneProgress {
    final start = nextMilestoneLevel - 10;
    final current = (highestUnlockedLevel - 1).clamp(start, nextMilestoneLevel);
    return ((current - start) / 10.0).clamp(0.0, 1.0);
  }

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      highestUnlockedLevel = prefs.getInt(_highestUnlockedKey) ?? 1;
      currentLevelNumber = prefs.getInt(_currentLevelKey) ?? 1;
      coins = prefs.getInt(_coinsKey) ?? 150;
      gems = prefs.getInt(_gemsKey) ?? 10;
      hapticsEnabled = prefs.getBool(_hapticsKey) ?? true;
      soundEnabled = prefs.getBool(_soundKey) ?? true;
      selectedBoardSkin = prefs.getString(_selectedBoardSkinKey) ?? 'classic';
      selectedScrewSkin = prefs.getString(_selectedScrewSkinKey) ?? 'steel';
      dailyStreakDay = prefs.getInt(_dailyStreakKey) ?? 0;
      lastDailyClaimDate = prefs.getString(_lastDailyDateKey);
      totalPlanksDropped = prefs.getInt(_planksDroppedKey) ?? 0;
      totalScrewsMoved = prefs.getInt(_screwsMovedKey) ?? 0;
      currentWinStreak = prefs.getInt(_winStreakKey) ?? 0;
      bestWinStreak = prefs.getInt(_bestStreakKey) ?? 0;
      dailyChallengesWon = prefs.getInt(_dailyChalWinsKey) ?? 0;
      lastDailyChallengeDate = prefs.getString(_lastDailyChalDateKey);

      for (final a in prefs.getStringList(_claimedAchievementsKey) ?? const []) {
        claimedAchievements.add(a);
      }

      for (final s in prefs.getStringList(_boardSkinsKey) ?? const []) {
        unlockedBoardSkins.add(s);
      }
      for (final s in prefs.getStringList(_screwSkinsKey) ?? const []) {
        unlockedScrewSkins.add(s);
      }
      for (final m in prefs.getStringList(_claimedMilestonesKey) ?? const []) {
        final v = int.tryParse(m);
        if (v != null) claimedMilestones.add(v);
      }
      for (final w in prefs.getStringList(_claimedWorldChestsKey) ?? const []) {
        final v = int.tryParse(w);
        if (v != null) claimedWorldChests.add(v);
      }

      for (final key in prefs.getKeys()) {
        if (key.startsWith(_starsPrefix)) {
          final numStr = key.substring(_starsPrefix.length);
          final levelNum = int.tryParse(numStr);
          if (levelNum != null) {
            final s = prefs.getInt(key);
            if (s != null) _stars[levelNum] = s;
          }
        }
      }
    } catch (_) {}
  }

  Future<({int coinsEarned, int gemsEarned})> recordWin(
    int levelNumber,
    int stars,
  ) async {
    final prev = _stars[levelNumber] ?? 0;
    final isFirstClear = prev == 0;
    final coinsEarned = isFirstClear ? (25 + stars * 10) : 10;
    final gemsEarned = (isFirstClear && levelNumber % 5 == 0) ? 2 : 0;

    coins += coinsEarned;
    gems += gemsEarned;

    final nextLevel = levelNumber + 1;
    var saveUnlock = false;

    if (stars > prev) {
      _stars[levelNumber] = stars;
    }
    if (nextLevel > highestUnlockedLevel) {
      highestUnlockedLevel = nextLevel;
      saveUnlock = true;
    }
    currentLevelNumber = nextLevel;

    try {
      final prefs = await SharedPreferences.getInstance();
      if (stars > prev) {
        await prefs.setInt('$_starsPrefix$levelNumber', stars);
      }
      if (saveUnlock) {
        await prefs.setInt(_highestUnlockedKey, highestUnlockedLevel);
      }
      await prefs.setInt(_currentLevelKey, currentLevelNumber);
      await prefs.setInt(_coinsKey, coins);
      await prefs.setInt(_gemsKey, gems);
    } catch (_) {}

    return (coinsEarned: coinsEarned, gemsEarned: gemsEarned);
  }

  Future<({int coins, int gems})?> claimMilestoneChest() async {
    if (!canClaimMilestone) return null;
    final m = nextMilestoneLevel;
    claimedMilestones.add(m);
    coins += 150;
    gems += 5;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        _claimedMilestonesKey,
        claimedMilestones.map((e) => '$e').toList(),
      );
      await prefs.setInt(_coinsKey, coins);
      await prefs.setInt(_gemsKey, gems);
    } catch (_) {}
    return (coins: 150, gems: 5);
  }

  Future<({int coins, int gems})?> claimWorldChest(int worldNumber) async {
    if (!canClaimWorldChest(worldNumber)) return null;
    claimedWorldChests.add(worldNumber);
    coins += 250;
    gems += 10;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        _claimedWorldChestsKey,
        claimedWorldChests.map((e) => '$e').toList(),
      );
      await prefs.setInt(_coinsKey, coins);
      await prefs.setInt(_gemsKey, gems);
    } catch (_) {}
    return (coins: 250, gems: 10);
  }

  Future<({int coins, int gems, int day})?> claimDailyReward() async {
    if (!canClaimDailyReward) return null;
    final day = nextDailyDay;
    final reward = kDailyRewards[day - 1];
    dailyStreakDay = day;
    lastDailyClaimDate = _todayKey();
    coins += reward.coins;
    gems += reward.gems;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_dailyStreakKey, dailyStreakDay);
      await prefs.setString(_lastDailyDateKey, lastDailyClaimDate!);
      await prefs.setInt(_coinsKey, coins);
      await prefs.setInt(_gemsKey, gems);
    } catch (_) {}
    return (coins: reward.coins, gems: reward.gems, day: day);
  }

  Future<bool> buyOrSelectBoardSkin(BoardSkin skin) async {
    if (!unlockedBoardSkins.contains(skin.id)) {
      if (gems < skin.gemCost) return false;
      gems -= skin.gemCost;
      unlockedBoardSkins.add(skin.id);
    }
    selectedBoardSkin = skin.id;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_gemsKey, gems);
      await prefs.setStringList(_boardSkinsKey, unlockedBoardSkins.toList());
      await prefs.setString(_selectedBoardSkinKey, selectedBoardSkin);
    } catch (_) {}
    return true;
  }

  Future<bool> buyOrSelectScrewSkin(ScrewSkin skin) async {
    if (!unlockedScrewSkins.contains(skin.id)) {
      if (gems < skin.gemCost) return false;
      gems -= skin.gemCost;
      unlockedScrewSkins.add(skin.id);
    }
    selectedScrewSkin = skin.id;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_gemsKey, gems);
      await prefs.setStringList(_screwSkinsKey, unlockedScrewSkins.toList());
      await prefs.setString(_selectedScrewSkinKey, selectedScrewSkin);
    } catch (_) {}
    return true;
  }

  Future<bool> spendCoins(int amount) async {
    if (coins < amount) return false;
    coins -= amount;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_coinsKey, coins);
    } catch (_) {}
    return true;
  }

  Future<bool> spendGems(int amount) async {
    if (gems < amount) return false;
    gems -= amount;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_gemsKey, gems);
    } catch (_) {}
    return true;
  }

  Future<void> addBonusCoins(int amount) async {
    coins += amount;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_coinsKey, coins);
    } catch (_) {}
  }

  Future<void> toggleHaptics() async {
    hapticsEnabled = !hapticsEnabled;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_hapticsKey, hapticsEnabled);
    } catch (_) {}
  }

  Future<void> toggleSound() async {
    soundEnabled = !soundEnabled;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_soundKey, soundEnabled);
    } catch (_) {}
  }

  Future<void> setCurrentLevel(int levelNumber) async {
    currentLevelNumber = levelNumber < 1 ? 1 : levelNumber;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_currentLevelKey, currentLevelNumber);
    } catch (_) {}
  }

  Future<void> recordMatchStats({
    required int planksDropped,
    required int moves,
    required bool won,
  }) async {
    totalPlanksDropped += planksDropped;
    totalScrewsMoved += moves;
    if (won) {
      currentWinStreak++;
      if (currentWinStreak > bestWinStreak) {
        bestWinStreak = currentWinStreak;
      }
    } else {
      currentWinStreak = 0;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_planksDroppedKey, totalPlanksDropped);
      await prefs.setInt(_screwsMovedKey, totalScrewsMoved);
      await prefs.setInt(_winStreakKey, currentWinStreak);
      await prefs.setInt(_bestStreakKey, bestWinStreak);
    } catch (_) {}
  }

  Future<({int coins, int gems})> recordDailyChallengeWin() async {
    lastDailyChallengeDate = _todayKey();
    dailyChallengesWon++;
    coins += 120;
    gems += 5;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_lastDailyChalDateKey, lastDailyChallengeDate!);
      await prefs.setInt(_dailyChalWinsKey, dailyChallengesWon);
      await prefs.setInt(_coinsKey, coins);
      await prefs.setInt(_gemsKey, gems);
    } catch (_) {}
    return (coins: 120, gems: 5);
  }

  Future<int?> claimAchievement(AchievementDef def) async {
    if (claimedAchievements.contains(def.id)) return null;
    if (def.current(this) < def.target) return null;
    claimedAchievements.add(def.id);
    gems += def.gemReward;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        _claimedAchievementsKey,
        claimedAchievements.toList(),
      );
      await prefs.setInt(_gemsKey, gems);
    } catch (_) {}
    return def.gemReward;
  }
}
