import '../services/progress_service.dart';

/// Definition of a claimable achievement / mission awarding Gems.
class AchievementDef {
  final String id;
  final String title;
  final String description;
  final int gemReward;
  final int target;
  final int Function(ProgressService progress) current;

  const AchievementDef({
    required this.id,
    required this.title,
    required this.description,
    required this.gemReward,
    required this.target,
    required this.current,
  });
}

final List<AchievementDef> kAchievements = [
  AchievementDef(
    id: 'first_win',
    title: 'First Steps',
    description: 'Complete 1 Level',
    gemReward: 2,
    target: 1,
    current: (p) => p.completedLevels,
  ),
  AchievementDef(
    id: 'planks_25',
    title: 'Timber Master',
    description: 'Drop 25 Planks',
    gemReward: 3,
    target: 25,
    current: (p) => p.totalPlanksDropped,
  ),
  AchievementDef(
    id: 'screws_50',
    title: 'Screwdriver Pro',
    description: 'Move 50 Screws',
    gemReward: 3,
    target: 50,
    current: (p) => p.totalScrewsMoved,
  ),
  AchievementDef(
    id: 'streak_5',
    title: 'Hot Streak',
    description: 'Reach a 5 Win Streak',
    gemReward: 4,
    target: 5,
    current: (p) => p.bestWinStreak,
  ),
  AchievementDef(
    id: 'stars_30',
    title: 'Star Collector',
    description: 'Earn 30 Total Stars',
    gemReward: 5,
    target: 30,
    current: (p) => p.totalStars,
  ),
  AchievementDef(
    id: 'world_2',
    title: 'World Explorer',
    description: 'Unlock World 2 (Level 16)',
    gemReward: 5,
    target: 16,
    current: (p) => p.highestUnlockedLevel,
  ),
  AchievementDef(
    id: 'daily_1',
    title: 'Daily Hero',
    description: 'Win 1 Daily Challenge',
    gemReward: 5,
    target: 1,
    current: (p) => p.dailyChallengesWon,
  ),
  AchievementDef(
    id: 'planks_150',
    title: 'Grand Architect',
    description: 'Drop 150 Planks',
    gemReward: 10,
    target: 150,
    current: (p) => p.totalPlanksDropped,
  ),
];
