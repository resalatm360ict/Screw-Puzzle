import 'dart:math' as math;

/// Categories for daily rotating tasks.
enum DailyTaskType {
  winLevels,
  dropPlanks,
  moveScrews,
  earnStars,
  winDailyChallenge,
}

/// A single daily task that rotates every calendar day.
class DailyTaskDef {
  final String id;
  final DailyTaskType type;
  final String title;
  final int target;
  final int coinReward;
  final int gemReward;

  const DailyTaskDef({
    required this.id,
    required this.type,
    required this.title,
    required this.target,
    required this.coinReward,
    required this.gemReward,
  });
}

const List<DailyTaskDef> _taskPool = [
  DailyTaskDef(
    id: 'win_2',
    type: DailyTaskType.winLevels,
    title: 'Win 2 Levels',
    target: 2,
    coinReward: 60,
    gemReward: 0,
  ),
  DailyTaskDef(
    id: 'win_3',
    type: DailyTaskType.winLevels,
    title: 'Win 3 Levels',
    target: 3,
    coinReward: 90,
    gemReward: 1,
  ),
  DailyTaskDef(
    id: 'planks_12',
    type: DailyTaskType.dropPlanks,
    title: 'Drop 12 Planks',
    target: 12,
    coinReward: 70,
    gemReward: 0,
  ),
  DailyTaskDef(
    id: 'planks_20',
    type: DailyTaskType.dropPlanks,
    title: 'Drop 20 Planks',
    target: 20,
    coinReward: 100,
    gemReward: 2,
  ),
  DailyTaskDef(
    id: 'screws_20',
    type: DailyTaskType.moveScrews,
    title: 'Move 20 Screws',
    target: 20,
    coinReward: 65,
    gemReward: 0,
  ),
  DailyTaskDef(
    id: 'stars_6',
    type: DailyTaskType.earnStars,
    title: 'Earn 6 Stars',
    target: 6,
    coinReward: 85,
    gemReward: 1,
  ),
  DailyTaskDef(
    id: 'daily_1',
    type: DailyTaskType.winDailyChallenge,
    title: 'Win Daily Challenge',
    target: 1,
    coinReward: 100,
    gemReward: 2,
  ),
];

/// Returns 3 distinct, deterministic daily tasks that change every calendar day.
List<DailyTaskDef> getDailyTasksForDate(DateTime date) {
  final seed = date.year * 10000 + date.month * 100 + date.day;
  final rng = math.Random(seed);
  final pool = List<DailyTaskDef>.from(_taskPool)..shuffle(rng);

  final picked = <DailyTaskDef>[];
  final usedTypes = <DailyTaskType>{};
  for (final task in pool) {
    if (usedTypes.add(task.type)) {
      picked.add(task);
      if (picked.length == 3) break;
    }
  }
  return picked;
}
