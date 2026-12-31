import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../game/achievements.dart';
import '../game/skins.dart';
import '../game/worlds.dart';
import '../services/progress_service.dart';
import '../services/sound_service.dart';
import '../widgets/confetti_overlay.dart';
import '../widgets/scenic_background.dart';
import '../widgets/wooden_ui.dart';
import 'game_screen.dart';

class HomeScreen extends StatefulWidget {
  final ProgressService progress;
  final SoundService sound;

  const HomeScreen({
    super.key,
    required this.progress,
    required this.sound,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late int _viewedWorld;
  int _confettiKey = 0;

  @override
  void initState() {
    super.initState();
    _viewedWorld = worldNumberForLevel(widget.progress.highestUnlockedLevel);
  }

  void _openLevel(int levelNumber) {
    final safeNum = levelNumber < 1 ? 1 : levelNumber;
    widget.progress.setCurrentLevel(safeNum);
    widget.sound.startMusic();
    Navigator.of(context)
        .push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 280),
        pageBuilder: (_, __, ___) => GameScreen(
          initialLevelNumber: safeNum,
          progress: widget.progress,
          sound: widget.sound,
        ),
        transitionsBuilder: (_, anim, __, child) => FadeTransition(
          opacity: anim,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.96, end: 1.0).animate(anim),
            child: child,
          ),
        ),
      ),
    )
        .then((_) {
      if (mounted) {
        setState(() {
          _viewedWorld =
              worldNumberForLevel(widget.progress.highestUnlockedLevel);
        });
      }
    });
  }

  Future<void> _claimWorldChest() async {
    final reward = await widget.progress.claimWorldChest(_viewedWorld);
    if (!mounted) return;
    if (reward != null) {
      widget.sound.playChest();
      setState(() => _confettiKey++);
      _showRewardDialog(
        title: 'WORLD CHEST!',
        coins: reward.coins,
        gems: reward.gems,
      );
    } else {
      final stars = widget.progress.starsInWorld(_viewedWorld);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.progress.claimedWorldChests.contains(_viewedWorld)
                ? 'World $_viewedWorld chest already claimed!'
                : 'Earn 30 stars in World $_viewedWorld to open ($stars/30)!',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _claimMilestoneChest() async {
    final reward = await widget.progress.claimMilestoneChest();
    if (!mounted) return;
    if (reward != null) {
      widget.sound.playChest();
      setState(() => _confettiKey++);
      _showRewardDialog(
        title: 'MILESTONE REWARD!',
        coins: reward.coins,
        gems: reward.gems,
      );
    }
  }

  void _openDailyChallenge() {
    Navigator.of(context)
        .push(
      MaterialPageRoute(
        builder: (_) => GameScreen(
          initialLevelNumber: widget.progress.highestUnlockedLevel,
          progress: widget.progress,
          sound: widget.sound,
          isDailyChallenge: true,
        ),
      ),
    )
        .then((_) {
      if (mounted) setState(() {});
    });
  }

  void _showAchievementsDialog() {
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 350, maxHeight: 520),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF7E4),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: WoodTheme.border, width: 3.5),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const WoodenBadge(text: 'ACHIEVEMENTS', fontSize: 18),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEDE0C6),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFC59B62), width: 1.6),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _statCell('Planks', '${widget.progress.totalPlanksDropped}'),
                      _statCell('Moves', '${widget.progress.totalScrewsMoved}'),
                      _statCell('Streak', '${widget.progress.bestWinStreak}'),
                      _statCell('Dailies', '${widget.progress.dailyChallengesWon}'),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: ListView.separated(
                    itemCount: kAchievements.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final a = kAchievements[i];
                      final val = a.current(widget.progress).clamp(0, a.target);
                      final claimed =
                          widget.progress.claimedAchievements.contains(a.id);
                      final ready = !claimed && val >= a.target;
                      return Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: ready
                              ? const Color(0xFFFFECB3)
                              : (claimed
                                  ? const Color(0xFFE0F2E1)
                                  : const Color(0xFFF3E5C8)),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: ready
                                ? const Color(0xFFFF9800)
                                : const Color(0xFFC59B62),
                            width: ready ? 2.2 : 1.5,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    a.title,
                                    style: const TextStyle(
                                      color: WoodTheme.textDark,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  Text(
                                    '${a.description} ($val/${a.target})',
                                    style: const TextStyle(
                                      color: Color(0xFF7D5832),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (claimed)
                              const Icon(Icons.check_circle,
                                  color: Color(0xFF2E7D32), size: 22)
                            else if (ready)
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF7B1FA2),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                ),
                                onPressed: () async {
                                  final g =
                                      await widget.progress.claimAchievement(a);
                                  if (g != null) {
                                    widget.sound.playChest();
                                    setDlg(() {});
                                    if (mounted) {
                                      setState(() => _confettiKey++);
                                    }
                                  }
                                },
                                child: Text(
                                  '+${a.gemReward}g',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 12,
                                  ),
                                ),
                              )
                            else
                              Text(
                                '+${a.gemReward}g',
                                style: const TextStyle(
                                  color: Color(0xFF7B1FA2),
                                  fontWeight: FontWeight.w900,
                                  fontSize: 12,
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                WoodenButton(
                  label: 'CLOSE',
                  secondary: true,
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _statCell(String label, String value) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: const TextStyle(
            color: WoodTheme.textDark,
            fontSize: 15,
            fontWeight: FontWeight.w900,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFF7D5832),
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  void _showDailyRewardsDialog() {
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 340),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF7E4),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: WoodTheme.border, width: 3.5),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const WoodenBadge(text: 'DAILY TASKS', fontSize: 18),
                const SizedBox(height: 10),
                ...widget.progress.todaysTasks.map((task) {
                  final cur = widget.progress
                      .progressForDailyTask(task)
                      .clamp(0, task.target);
                  final claimed =
                      widget.progress.claimedDailyTasks.contains(task.id);
                  final ready = !claimed && cur >= task.target;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: ready
                          ? const Color(0xFFFFECB3)
                          : (claimed
                              ? const Color(0xFFE0F2E1)
                              : const Color(0xFFF3E5C8)),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: ready
                            ? const Color(0xFFFF9800)
                            : const Color(0xFFC59B62),
                        width: ready ? 2 : 1.4,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${task.title} ($cur/${task.target})',
                                style: const TextStyle(
                                  color: WoodTheme.textDark,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 3),
                              LinearProgressIndicator(
                                value: cur / task.target,
                                minHeight: 5,
                                backgroundColor: const Color(0xFFCBB68E),
                                color: const Color(0xFFFF9800),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (claimed)
                          const Icon(Icons.check_circle,
                              color: Color(0xFF2E7D32), size: 20)
                        else if (ready)
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFFF9800),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                            ),
                            onPressed: () async {
                              final r =
                                  await widget.progress.claimDailyTask(task);
                              if (r != null) {
                                widget.sound.playChest();
                                setDlg(() {});
                                if (mounted) {
                                  setState(() => _confettiKey++);
                                }
                              }
                            },
                            child: const Text(
                              'CLAIM',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          )
                        else
                          Text(
                            task.gemReward > 0
                                ? '+${task.coinReward}c +${task.gemReward}g'
                                : '+${task.coinReward}c',
                            style: const TextStyle(
                              color: Color(0xFFE65100),
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 8),
                const Divider(height: 1),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: List.generate(7, (i) {
                    final day = i + 1;
                    final r = kDailyRewards[i];
                    final isNext = day == widget.progress.nextDailyDay &&
                        widget.progress.canClaimDailyReward;
                    final claimed = day <= widget.progress.dailyStreakDay &&
                        !widget.progress.canClaimDailyReward;
                    return Container(
                      width: 72,
                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                      decoration: BoxDecoration(
                        color: isNext
                            ? const Color(0xFFFFECB3)
                            : (claimed
                                ? const Color(0xFFC8E6C9)
                                : const Color(0xFFEDE0C6)),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isNext
                              ? const Color(0xFFFF9800)
                              : WoodTheme.border,
                          width: isNext ? 2.4 : 1.5,
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            'DAY $day',
                            style: const TextStyle(
                              color: WoodTheme.textDark,
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 4),
                          if (claimed)
                            const Icon(Icons.check_circle,
                                color: Color(0xFF2E7D32), size: 22)
                          else ...[
                            if (r.coins > 0)
                              Text(
                                '+${r.coins}c',
                                style: const TextStyle(
                                  color: Color(0xFFE65100),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            if (r.gems > 0)
                              Text(
                                '+${r.gems}g',
                                style: const TextStyle(
                                  color: Color(0xFF7B1FA2),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                          ],
                        ],
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 16),
                if (widget.progress.canClaimDailyReward)
                  WoodenButton(
                    label: 'CLAIM DAY ${widget.progress.nextDailyDay}',
                    icon: Icons.card_giftcard_rounded,
                    onPressed: () async {
                      final res = await widget.progress.claimDailyReward();
                      if (res != null && ctx.mounted) {
                        widget.sound.playChest();
                        Navigator.of(ctx).pop();
                        setState(() => _confettiKey++);
                        _showRewardDialog(
                          title: 'DAY ${res.day} REWARD!',
                          coins: res.coins,
                          gems: res.gems,
                        );
                      }
                    },
                  )
                else
                  WoodenButton(
                    label: 'CLAIMED TODAY',
                    secondary: true,
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showSkinsShopDialog() {
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 350),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF7E4),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: WoodTheme.border, width: 3.5),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const WoodenBadge(text: 'SKINS SHOP', fontSize: 18),
                  const SizedBox(height: 6),
                  Text(
                    'Your Gems: ${widget.progress.gems}',
                    style: const TextStyle(
                      color: Color(0xFF7B1FA2),
                      fontWeight: FontWeight.w900,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Board Themes',
                      style: TextStyle(
                        color: WoodTheme.textDark,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: kBoardSkins.map((skin) {
                      final owned =
                          widget.progress.unlockedBoardSkins.contains(skin.id);
                      final equipped =
                          widget.progress.selectedBoardSkin == skin.id;
                      return InkWell(
                        onTap: () async {
                          final ok =
                              await widget.progress.buyOrSelectBoardSkin(skin);
                          if (ok) {
                            widget.sound.playBooster();
                            setDlg(() {});
                            if (mounted) setState(() {});
                          } else if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Not enough Gems!'),
                                duration: Duration(seconds: 1),
                              ),
                            );
                          }
                        },
                        child: Container(
                          width: 138,
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [skin.gradStart, skin.gradEnd],
                            ),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: equipped
                                  ? const Color(0xFF43A047)
                                  : skin.border,
                              width: equipped ? 3 : 2,
                            ),
                          ),
                          child: Column(
                            children: [
                              Text(
                                skin.name,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w900,
                                  shadows: [
                                    Shadow(color: Colors.black54, blurRadius: 2),
                                  ],
                                ),
                              ),
                              Text(
                                equipped
                                    ? 'EQUIPPED'
                                    : (owned ? 'TAP TO USE' : '${skin.gemCost} Gems'),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  shadows: [
                                    Shadow(color: Colors.black54, blurRadius: 2),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Screw Styles',
                      style: TextStyle(
                        color: WoodTheme.textDark,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: kScrewSkins.map((skin) {
                      final owned =
                          widget.progress.unlockedScrewSkins.contains(skin.id);
                      final equipped =
                          widget.progress.selectedScrewSkin == skin.id;
                      return InkWell(
                        onTap: () async {
                          final ok =
                              await widget.progress.buyOrSelectScrewSkin(skin);
                          if (ok) {
                            widget.sound.playBooster();
                            setDlg(() {});
                            if (mounted) setState(() {});
                          } else if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Not enough Gems!'),
                                duration: Duration(seconds: 1),
                              ),
                            );
                          }
                        },
                        child: Container(
                          width: 138,
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEDE0C6),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: equipped
                                  ? const Color(0xFF43A047)
                                  : WoodTheme.border,
                              width: equipped ? 3 : 2,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 22,
                                height: 22,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: RadialGradient(
                                    colors: [skin.capLight, skin.capDark],
                                  ),
                                  border: Border.all(color: skin.rim, width: 1.5),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      skin.name,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: WoodTheme.textDark,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    Text(
                                      equipped
                                          ? 'EQUIPPED'
                                          : (owned
                                              ? 'TAP TO USE'
                                              : '${skin.gemCost} Gems'),
                                      style: const TextStyle(
                                        color: Color(0xFF7B1FA2),
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  WoodenButton(
                    label: 'CLOSE',
                    secondary: true,
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showRewardDialog({
    required String title,
    required int coins,
    required int gems,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 300),
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF7E4),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: WoodTheme.border, width: 3.5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              WoodenBadge(text: title, fontSize: 18),
              const SizedBox(height: 16),
              const Icon(
                Icons.inventory_2_rounded,
                size: 56,
                color: Color(0xFFD9821E),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.monetization_on_rounded,
                      color: Color(0xFFFFB300), size: 28),
                  const SizedBox(width: 6),
                  Text(
                    '+$coins',
                    style: const TextStyle(
                      color: WoodTheme.textDark,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(width: 20),
                  const Icon(Icons.diamond_rounded,
                      color: Color(0xFFAB47BC), size: 26),
                  const SizedBox(width: 6),
                  Text(
                    '+$gems',
                    style: const TextStyle(
                      color: WoodTheme.textDark,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              WoodenButton(
                label: 'AWESOME!',
                onPressed: () => Navigator.of(ctx).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSettingsDialog() {
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 300),
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF7E4),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: WoodTheme.border, width: 3.5),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const WoodenBadge(text: 'SETTINGS', fontSize: 19),
                const SizedBox(height: 16),
                SwitchListTile(
                  title: const Text(
                    'Background Music',
                    style: TextStyle(
                      color: WoodTheme.textDark,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  activeThumbColor: const Color(0xFF7CB342),
                  value: widget.progress.musicEnabled,
                  onChanged: (_) async {
                    await widget.progress.toggleMusic();
                    await widget.sound.setMusicEnabled(
                      widget.progress.musicEnabled,
                    );
                    setDlgState(() {});
                    if (mounted) setState(() {});
                  },
                ),
                SwitchListTile(
                  title: const Text(
                    'Sound Effects',
                    style: TextStyle(
                      color: WoodTheme.textDark,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  activeThumbColor: const Color(0xFF7CB342),
                  value: widget.progress.soundEnabled,
                  onChanged: (_) async {
                    await widget.progress.toggleSound();
                    widget.sound.enabled = widget.progress.soundEnabled;
                    setDlgState(() {});
                    if (mounted) setState(() {});
                  },
                ),
                SwitchListTile(
                  title: const Text(
                    'Vibration / Haptics',
                    style: TextStyle(
                      color: WoodTheme.textDark,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  activeThumbColor: const Color(0xFF7CB342),
                  value: widget.progress.hapticsEnabled,
                  onChanged: (_) async {
                    await widget.progress.toggleHaptics();
                    setDlgState(() {});
                    if (mounted) setState(() {});
                  },
                ),
                const Divider(),
                Text(
                  'Profile Level: ${widget.progress.playerProfileLevel}\nTotal Stars: ${widget.progress.totalStars}\nCompleted: ${widget.progress.completedLevels}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: WoodTheme.textDark,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 16),
                WoodenButton(
                  label: 'CLOSE',
                  secondary: true,
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final world = getWorld(_viewedWorld);
    final starsInWorld = widget.progress.starsInWorld(_viewedWorld);
    final starRatio = (starsInWorld / kMaxStarsPerWorld).clamp(0.0, 1.0);
    final worldChestReady = widget.progress.canClaimWorldChest(_viewedWorld);
    final maxViewableWorld = ProgressService.unlockAllLevelsForTesting
        ? 999
        : worldNumberForLevel(widget.progress.highestUnlockedLevel) + 1;
    final nextMilestone = widget.progress.nextMilestoneLevel;
    final canClaimMilestone = widget.progress.canClaimMilestone;

    return Scaffold(
      body: Stack(
        children: [
          ScenicWorldBackground(
        world: world,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Column(
                  children: [
                    // 1. Top HUD: Avatar | World Plaque | Coins & Gems
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        _buildAvatarBadge(),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildWorldBanner(world, maxViewableWorld),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            _buildCurrencyPill(
                              icon: Icons.monetization_on_rounded,
                              iconColor: const Color(0xFFFFCA28),
                              value: '${widget.progress.coins}',
                              onPlus: () async {
                                await widget.progress.addBonusCoins(25);
                                if (mounted) {
                                  setState(() {});
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('+25 Bonus Coins added!'),
                                      duration: Duration(seconds: 1),
                                    ),
                                  );
                                }
                              },
                            ),
                            const SizedBox(height: 5),
                            _buildCurrencyPill(
                              icon: Icons.diamond_rounded,
                              iconColor: const Color(0xFFBA68C8),
                              value: '${widget.progress.gems}',
                              onPlus: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Earn Gems every 5th level & from Chests!',
                                    ),
                                    duration: Duration(seconds: 2),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // 2. Second HUD Row: Stars Progress + World Chest | Daily | Skins | Settings
                    Row(
                      children: [
                        Expanded(
                          child: _buildStarProgressRow(
                            starsInWorld,
                            starRatio,
                            worldChestReady,
                          ),
                        ),
                        const SizedBox(width: 6),
                        WoodenIconButton(
                          icon: Icons.emoji_events_rounded,
                          size: 38,
                          tooltip: 'Achievements',
                          badge: widget.progress.claimableAchievementCount > 0
                              ? '${widget.progress.claimableAchievementCount}'
                              : null,
                          onTap: _showAchievementsDialog,
                        ),
                        const SizedBox(width: 6),
                        WoodenIconButton(
                          icon: Icons.card_giftcard_rounded,
                          size: 38,
                          tooltip: 'Daily Rewards',
                          badge: (widget.progress.canClaimDailyReward ||
                                  widget.progress.claimableDailyTaskCount > 0)
                              ? '!'
                              : null,
                          onTap: _showDailyRewardsDialog,
                        ),
                        const SizedBox(width: 6),
                        WoodenIconButton(
                          icon: Icons.palette_rounded,
                          size: 38,
                          tooltip: 'Skins Shop',
                          onTap: _showSkinsShopDialog,
                        ),
                        const SizedBox(width: 6),
                        WoodenIconButton(
                          icon: Icons.settings_rounded,
                          size: 38,
                          tooltip: 'Settings',
                          onTap: _showSettingsDialog,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // 3. Parchment "SELECT LEVEL" Card
                    Expanded(
                      child: Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.topCenter,
                        children: [
                          Container(
                            margin: const EdgeInsets.only(top: 18, bottom: 22),
                            padding: const EdgeInsets.fromLTRB(14, 34, 14, 34),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF7E4),
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(
                                color: const Color(0xFFC58B43),
                                width: 5,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x4A2E1A08),
                                  offset: Offset(0, 8),
                                  blurRadius: 16,
                                ),
                              ],
                            ),
                            child: Column(
                              children: [
                                // 4-column grid of the 15 levels in this world
                                Expanded(
                                  child: GridView.builder(
                                    physics: const BouncingScrollPhysics(),
                                    itemCount: kLevelsPerWorld,
                                    gridDelegate:
                                        const SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 4,
                                      mainAxisSpacing: 10,
                                      crossAxisSpacing: 10,
                                      childAspectRatio: 0.88,
                                    ),
                                    itemBuilder: (_, idx) {
                                      final levelNum = world.startLevel + idx;
                                      return _buildLevelTile(levelNum);
                                    },
                                  ),
                                ),
                                const SizedBox(height: 10),
                                // Bottom Milestone Chest Bar
                                _buildMilestoneBar(
                                  nextMilestone,
                                  canClaimMilestone,
                                ),
                              ],
                            ),
                          ),

                          // Top overlapping "SELECT LEVEL" wooden plaque
                          Positioned(
                            top: 0,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 28,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color(0xFFC98C47),
                                    Color(0xFF9E6428),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: const Color(0xFF5A3410),
                                  width: 2.6,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x40000000),
                                    offset: Offset(0, 4),
                                    blurRadius: 6,
                                  ),
                                ],
                              ),
                              child: const Text(
                                'SELECT LEVEL',
                                style: TextStyle(
                                  color: Color(0xFFFFF8E1),
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.0,
                                  shadows: [
                                    Shadow(
                                      color: Color(0x883A1E05),
                                      offset: Offset(0, 2),
                                      blurRadius: 2,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),

                          // Top-right jump-to-current circle button
                          Positioned(
                            top: 6,
                            right: 6,
                            child: InkWell(
                              onTap: () {
                                setState(() {
                                  _viewedWorld = worldNumberForLevel(
                                    widget.progress.highestUnlockedLevel,
                                  );
                                });
                              },
                              child: Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFFE6B56A),
                                      Color(0xFFB87C35),
                                    ],
                                  ),
                                  border: Border.all(
                                    color: const Color(0xFF5A3410),
                                    width: 2.2,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.my_location_rounded,
                                  size: 18,
                                  color: WoodTheme.textDark,
                                ),
                              ),
                            ),
                          ),

                          // Bottom overlapping Red Ribbon "PLAY" + "DAILY" buttons
                          Positioned(
                            bottom: 2,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                InkWell(
                                  onTap: () => _openLevel(
                                    widget.progress.highestUnlockedLevel,
                                  ),
                                  borderRadius: BorderRadius.circular(14),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 26,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Color(0xFFF07160),
                                          Color(0xFFD34434),
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: const Color(0xFF6B2018),
                                        width: 2.6,
                                      ),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Color(0x44000000),
                                          offset: Offset(0, 4),
                                          blurRadius: 8,
                                        ),
                                      ],
                                    ),
                                    child: Text(
                                      'PLAY LV ${widget.progress.highestUnlockedLevel}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.6,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                InkWell(
                                  onTap: _openDailyChallenge,
                                  borderRadius: BorderRadius.circular(14),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: widget.progress
                                                .canPlayDailyChallengeToday
                                            ? const [
                                                Color(0xFFAB47BC),
                                                Color(0xFF7B1FA2),
                                              ]
                                            : const [
                                                Color(0xFF90A4AE),
                                                Color(0xFF607D8B),
                                              ],
                                      ),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: const Color(0xFF3E1852),
                                        width: 2.4,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          widget.progress
                                                  .canPlayDailyChallengeToday
                                              ? Icons.local_fire_department_rounded
                                              : Icons.check_circle_rounded,
                                          color: Colors.white,
                                          size: 18,
                                        ),
                                        const SizedBox(width: 4),
                                        const Text(
                                          'DAILY',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
          if (_confettiKey > 0) ConfettiOverlay(triggerKey: _confettiKey),
        ],
      ),
    );
  }

  Widget _buildAvatarBadge() {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              colors: [Color(0xFFF6D673), Color(0xFFB87C35)],
            ),
            border: Border.all(color: const Color(0xFF5A3410), width: 2.5),
          ),
          child: const Icon(
            Icons.person_rounded,
            size: 30,
            color: WoodTheme.textDark,
          ),
        ),
        Positioned(
          right: -2,
          bottom: -2,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(
              color: const Color(0xFFD9821E),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFF5A3410), width: 1.5),
            ),
            child: Text(
              '${widget.progress.playerProfileLevel}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWorldBanner(WorldDef world, int maxViewableWorld) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFC98C47), Color(0xFF945A21)],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF5A3410), width: 2.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            offset: Offset(0, 3),
            blurRadius: 4,
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          InkWell(
            onTap: _viewedWorld > 1
                ? () => setState(() => _viewedWorld--)
                : null,
            child: Icon(
              Icons.chevron_left_rounded,
              color: _viewedWorld > 1 ? Colors.white : Colors.white38,
              size: 22,
            ),
          ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'WORLD ${world.number}:',
                  style: const TextStyle(
                    color: Color(0xFFFFECB3),
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.6,
                  ),
                ),
                Text(
                  world.name,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.3,
                  ),
                ),
              ],
            ),
          ),
          InkWell(
            onTap: _viewedWorld < maxViewableWorld
                ? () => setState(() => _viewedWorld++)
                : null,
            child: Icon(
              Icons.chevron_right_rounded,
              color: _viewedWorld < maxViewableWorld
                  ? Colors.white
                  : Colors.white38,
              size: 22,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrencyPill({
    required IconData icon,
    required Color iconColor,
    required String value,
    required VoidCallback onPlus,
  }) {
    return Container(
      height: 24,
      padding: const EdgeInsets.only(left: 4, right: 2),
      decoration: BoxDecoration(
        color: const Color(0xD95A3410),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE6B56A), width: 1.4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: iconColor, size: 15),
          const SizedBox(width: 4),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 28),
            child: Text(
              value,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11.5,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 3),
          InkWell(
            onTap: onPlus,
            child: Container(
              width: 17,
              height: 17,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFF66BB6A),
              ),
              child: const Icon(Icons.add, size: 12, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStarProgressRow(
    int starsInWorld,
    double ratio,
    bool chestReady,
  ) {
    return InkWell(
      onTap: _claimWorldChest,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: const Color(0xE85A3410),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: chestReady ? const Color(0xFFFFD54F) : const Color(0xFFE6B56A),
            width: chestReady ? 2.4 : 1.8,
          ),
        ),
        child: Row(
          children: [
            const Icon(Icons.star_rounded, color: Color(0xFFFFCA28), size: 22),
            const SizedBox(width: 6),
            Expanded(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    height: 16,
                    decoration: BoxDecoration(
                      color: const Color(0xFF3E2208),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: math.max(0.06, ratio),
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFFCA28), Color(0xFFFF9800)],
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Text(
                    '$starsInWorld / $kMaxStarsPerWorld Stars',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                      shadows: [Shadow(color: Colors.black54, blurRadius: 2)],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Icon(
              Icons.inventory_2_rounded,
              size: 22,
              color: chestReady
                  ? const Color(0xFFFFD54F)
                  : const Color(0xFFD7A86E),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLevelTile(int levelNum) {
    final unlocked = widget.progress.isUnlocked(levelNum);
    final stars = widget.progress.starsForLevel(levelNum);
    final isCurrent = levelNum == widget.progress.highestUnlockedLevel;
    final isCompleted = unlocked && !isCurrent && stars > 0;

    if (!unlocked) {
      return Container(
        decoration: BoxDecoration(
          color: const Color(0xFFEDE0C6),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFD4C19C), width: 2),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.lock_rounded,
              color: Color(0xFFC59646),
              size: 26,
            ),
            const SizedBox(height: 2),
            Text(
              '$levelNum',
              style: const TextStyle(
                color: Color(0xFF9C7D51),
                fontSize: 13,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      );
    }

    return InkWell(
      onTap: () => _openLevel(levelNum),
      borderRadius: BorderRadius.circular(14),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: isCurrent
                    ? const [Color(0xFFFFF176), Color(0xFFFFB300)]
                    : const [Color(0xFFFED26D), Color(0xFFDF9226)],
              ),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isCurrent
                    ? const Color(0xFFFFF8E1)
                    : const Color(0xFF9C5E18),
                width: isCurrent ? 2.8 : 2.2,
              ),
              boxShadow: isCurrent
                  ? const [
                      BoxShadow(
                        color: Color(0xAAFFD54F),
                        blurRadius: 10,
                        spreadRadius: 1,
                      ),
                    ]
                  : const [
                      BoxShadow(
                        color: Color(0x333D220A),
                        offset: Offset(0, 3),
                        blurRadius: 3,
                      ),
                    ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '$levelNum',
                  style: const TextStyle(
                    color: WoodTheme.textDark,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    3,
                    (s) => Icon(
                      Icons.star_rounded,
                      size: 13,
                      color: s < stars
                          ? const Color(0xFFFFF3E0)
                          : const Color(0x554E2A0B),
                    ),
                  ),
                ),
                if (isCurrent) ...[
                  const SizedBox(height: 2),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 1.5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF6B3E12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'PLAY',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 8.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (isCompleted)
            Positioned(
              top: -4,
              right: -4,
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF66BB6A),
                  border: Border.all(color: Colors.white, width: 1.8),
                ),
                child: const Icon(Icons.check, size: 12, color: Colors.white),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMilestoneBar(int nextMilestone, bool canClaim) {
    return InkWell(
      onTap: canClaim ? _claimMilestoneChest : null,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: canClaim ? const Color(0xFFFFECB3) : const Color(0xFFF3E5C8),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: canClaim ? const Color(0xFFFF9800) : const Color(0xFFC59B62),
            width: 2,
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.inventory_2_rounded,
              size: 32,
              color: canClaim
                  ? const Color(0xFFFF8F00)
                  : const Color(0xFFA66B2B),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    canClaim
                        ? 'Claim Level $nextMilestone Reward!'
                        : 'Reward at Level $nextMilestone',
                    style: const TextStyle(
                      color: WoodTheme.textDark,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Container(
                    height: 10,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBB68E),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: canClaim
                            ? 1.0
                            : math.max(0.05, widget.progress.milestoneProgress),
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFFCA28), Color(0xFFF57C00)],
                            ),
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (canClaim) ...[
              const SizedBox(width: 8),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 16,
                color: Color(0xFFE65100),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
