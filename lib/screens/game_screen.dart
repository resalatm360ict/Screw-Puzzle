import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../game/level_generator.dart';
import '../game/physics_engine.dart';
import '../game/skins.dart';
import '../services/ad_service.dart';
import '../services/progress_service.dart';
import '../services/sound_service.dart';
import '../widgets/board_painter.dart';
import '../widgets/confetti_overlay.dart';
import '../widgets/wooden_ui.dart';

class GameScreen extends StatefulWidget {
  final int initialLevelNumber;
  final ProgressService progress;
  final SoundService sound;
  final bool isDailyChallenge;

  const GameScreen({
    super.key,
    required this.initialLevelNumber,
    required this.progress,
    required this.sound,
    this.isDailyChallenge = false,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  late int _levelNumber;
  late ScrewPuzzleController _controller;
  late Ticker _ticker;
  Duration _lastElapsed = Duration.zero;
  bool _endDialogShown = false;

  @override
  void initState() {
    super.initState();
    _levelNumber = widget.initialLevelNumber < 1 ? 1 : widget.initialLevelNumber;
    _controller = ScrewPuzzleController(
      widget.isDailyChallenge
          ? getDailyChallengeLevel(DateTime.now())
          : getLevel(_levelNumber),
      sound: widget.sound,
      hapticsEnabled: widget.progress.hapticsEnabled,
    );
    _controller.onScrewRemovedByBooster = () async {
      await widget.progress.spendGems(2);
      if (mounted) setState(() {});
    };
    _controller.addListener(_onControllerChanged);

    _ticker = createTicker((elapsed) {
      if (_lastElapsed == Duration.zero) {
        _lastElapsed = elapsed;
        return;
      }
      final dt = (elapsed - _lastElapsed).inMicroseconds / 1e6;
      _lastElapsed = elapsed;
      _controller.tick(dt);
    });
    _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    if (!mounted) return;
    if (_controller.isWon && !_endDialogShown) {
      _endDialogShown = true;
      widget.progress.recordMatchStats(
        planksDropped: _controller.planksDropped,
        moves: _controller.movesCount,
        won: true,
      );
      if (widget.isDailyChallenge) {
        widget.progress.recordDailyChallengeWin().then((reward) {
          if (mounted) _showWinDialog(reward.coins, reward.gems);
        });
      } else {
        widget.progress
            .recordWin(_controller.currentLevel.number, _controller.earnedStars)
            .then((reward) {
          if (mounted) _showWinDialog(reward.coinsEarned, reward.gemsEarned);
        });
      }
    } else if (_controller.isLost && !_endDialogShown) {
      _endDialogShown = true;
      widget.progress.recordMatchStats(
        planksDropped: _controller.planksDropped,
        moves: _controller.movesCount,
        won: false,
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showLoseDialog();
      });
    }
  }

  void _loadLevel(int levelNumber) {
    setState(() {
      _levelNumber = levelNumber < 1 ? 1 : levelNumber;
      _endDialogShown = false;
      _lastElapsed = Duration.zero;
      widget.progress.setCurrentLevel(_levelNumber);
      _controller.loadLevel(getLevel(_levelNumber));
    });
  }

  void _restart() {
    setState(() {
      _endDialogShown = false;
      _lastElapsed = Duration.zero;
      _controller.loadLevel(
        widget.isDailyChallenge
            ? getDailyChallengeLevel(DateTime.now())
            : getLevel(_levelNumber),
      );
    });
  }

  Offset _toVirtualPos(Offset localPosition, BoxConstraints constraints) {
    final w = constraints.maxWidth <= 0 ? 1.0 : constraints.maxWidth;
    final h = constraints.maxHeight <= 0 ? 1.0 : constraints.maxHeight;
    final vx = (localPosition.dx / w) * ScrewPuzzleController.boardWidth;
    final vy = (localPosition.dy / h) * ScrewPuzzleController.boardHeight;
    return Offset(vx, vy);
  }

  void _showPauseDialog() {
    _controller.setPaused(true);
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _buildWoodenDialog(
        title: 'PAUSED',
        children: [
          WoodenButton(
            label: 'RESUME',
            icon: Icons.play_arrow_rounded,
            onPressed: () {
              Navigator.of(ctx).pop();
              _controller.setPaused(false);
            },
          ),
          const SizedBox(height: 12),
          WoodenButton(
            label: 'RESTART',
            icon: Icons.refresh_rounded,
            secondary: true,
            onPressed: () {
              Navigator.of(ctx).pop();
              _restart();
            },
          ),
          const SizedBox(height: 12),
          WoodenButton(
            label: 'HOME',
            icon: Icons.home_rounded,
            secondary: true,
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
    );
  }

  void _showWinDialog(int coinsEarned, int gemsEarned) {
    final stars = _controller.earnedStars;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _buildWoodenDialog(
        title: 'LEVEL COMPLETE!',
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              3,
              (i) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Icon(
                  Icons.star_rounded,
                  size: 42,
                  color: i < stars
                      ? const Color(0xFFFFB300)
                      : const Color(0x444E2A0B),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.monetization_on_rounded,
                  color: Color(0xFFFFB300), size: 22),
              const SizedBox(width: 4),
              Text(
                '+$coinsEarned',
                style: const TextStyle(
                  color: WoodTheme.textDark,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
              if (gemsEarned > 0) ...[
                const SizedBox(width: 14),
                const Icon(Icons.diamond_rounded,
                    color: Color(0xFFAB47BC), size: 20),
                const SizedBox(width: 4),
                Text(
                  '+$gemsEarned',
                  style: const TextStyle(
                    color: WoodTheme.textDark,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Moves: ${_controller.movesCount}   •   Time left: ${_controller.remainingSeconds.ceil()}s',
            style: const TextStyle(
              color: WoodTheme.textDark,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 18),
          WoodenButton(
            label: '2x COINS (+$coinsEarned)',
            icon: Icons.play_circle_fill_rounded,
            onPressed: () async {
              final ok = await AdService.showRewardedAd(
                ctx,
                rewardLabel: '+$coinsEarned Bonus Coins',
              );
              if (ok) {
                await widget.progress.addBonusCoins(coinsEarned);
                if (mounted) setState(() {});
              }
              if (ctx.mounted) {
                Navigator.of(ctx).pop();
                if (widget.isDailyChallenge) {
                  Navigator.of(context).pop();
                } else {
                  _loadLevel(_levelNumber + 1);
                }
              }
            },
          ),
          const SizedBox(height: 10),
          if (widget.isDailyChallenge)
            WoodenButton(
              label: 'DONE',
              icon: Icons.check_rounded,
              onPressed: () {
                Navigator.of(ctx).pop();
                Navigator.of(context).pop();
              },
            )
          else
            WoodenButton(
              label: 'NEXT LEVEL',
              icon: Icons.arrow_forward_rounded,
              onPressed: () {
                Navigator.of(ctx).pop();
                _loadLevel(_levelNumber + 1);
              },
            ),
          const SizedBox(height: 12),
          WoodenButton(
            label: 'REPLAY',
            icon: Icons.refresh_rounded,
            secondary: true,
            onPressed: () {
              Navigator.of(ctx).pop();
              _restart();
            },
          ),
          if (!widget.isDailyChallenge) ...[
            const SizedBox(height: 12),
            WoodenButton(
              label: 'HOME',
              icon: Icons.home_rounded,
              secondary: true,
              onPressed: () {
                Navigator.of(ctx).pop();
                Navigator.of(context).pop();
              },
            ),
          ],
        ],
      ),
    );
  }

  void _showLoseDialog() {
    final byBomb = _controller.lostByBomb;
    final canBuyTime = !byBomb && widget.progress.coins >= 50;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _buildWoodenDialog(
        title: byBomb ? 'BOMB EXPLODED!' : "TIME'S UP!",
        children: [
          Icon(
            byBomb ? Icons.warning_amber_rounded : Icons.timer_off_rounded,
            size: 52,
            color: const Color(0xFFE53935),
          ),
          const SizedBox(height: 16),
          if (!byBomb) ...[
            WoodenButton(
              label: 'FREE +30s (AD)',
              icon: Icons.play_circle_fill_rounded,
              onPressed: () async {
                final ok = await AdService.showRewardedAd(
                  ctx,
                  rewardLabel: '+30s Extra Time',
                );
                if (ok && ctx.mounted) {
                  Navigator.of(ctx).pop();
                  setState(() {
                    _endDialogShown = false;
                    _controller.remainingSeconds = 30.0;
                    _controller.isLost = false;
                  });
                }
              },
            ),
            const SizedBox(height: 10),
          ],
          if (canBuyTime) ...[
            WoodenButton(
              label: '+30s TIME (50 COINS)',
              icon: Icons.monetization_on_rounded,
              onPressed: () async {
                final ok = await widget.progress.spendCoins(50);
                if (ok && ctx.mounted) {
                  Navigator.of(ctx).pop();
                  setState(() {
                    _endDialogShown = false;
                    _controller.remainingSeconds = 30.0;
                    _controller.isLost = false;
                  });
                }
              },
            ),
            const SizedBox(height: 12),
          ],
          WoodenButton(
            label: 'TRY AGAIN',
            icon: Icons.refresh_rounded,
            secondary: canBuyTime,
            onPressed: () {
              Navigator.of(ctx).pop();
              _restart();
            },
          ),
          const SizedBox(height: 12),
          WoodenButton(
            label: 'HOME',
            icon: Icons.home_rounded,
            secondary: true,
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
    );
  }

  void _showLevelPicker() {
    _controller.setPaused(true);
    final itemCount = math.max(25, widget.progress.highestUnlockedLevel + 10);
    showDialog(
      context: context,
      builder: (ctx) => _buildWoodenDialog(
        title: 'LEVELS',
        children: [
          SizedBox(
            height: 280,
            child: GridView.builder(
              itemCount: itemCount,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 5,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
              ),
              itemBuilder: (_, idx) {
                final levelNum = idx + 1;
                final active = levelNum == _levelNumber;
                final unlocked = widget.progress.isUnlocked(levelNum);
                return Opacity(
                  opacity: unlocked ? 1.0 : 0.5,
                  child: InkWell(
                    onTap: unlocked
                        ? () {
                            Navigator.of(ctx).pop();
                            _loadLevel(levelNum);
                          }
                        : null,
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      decoration: BoxDecoration(
                        color: active ? const Color(0xFFF6D673) : WoodTheme.woodLight,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: active ? const Color(0xFF4E2A0B) : WoodTheme.border,
                          width: active ? 2.6 : 1.8,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: unlocked
                          ? Text(
                              '$levelNum',
                              style: const TextStyle(
                                color: WoodTheme.textDark,
                                fontWeight: FontWeight.w900,
                                fontSize: 14,
                              ),
                            )
                          : const Icon(
                              Icons.lock_rounded,
                              size: 16,
                              color: WoodTheme.textDark,
                            ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 14),
          WoodenButton(
            label: 'RESUME',
            secondary: true,
            onPressed: () {
              Navigator.of(ctx).pop();
              _controller.setPaused(false);
            },
          ),
        ],
      ),
    ).then((_) {
      if (mounted && _controller.isPaused && !_endDialogShown) {
        _controller.setPaused(false);
      }
    });
  }

  Widget _buildWoodenDialog({
    required String title,
    required List<Widget> children,
  }) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 330),
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: WoodTheme.screenBg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: WoodTheme.border, width: 3.0),
          boxShadow: const [
            BoxShadow(
              color: Color(0x45000000),
              offset: Offset(0, 8),
              blurRadius: 18,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            WoodenBadge(text: title, fontSize: 19),
            const SizedBox(height: 18),
            ...children,
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final difficulty = difficultyLabelForLevel(_controller.currentLevel.number);
    return Scaffold(
      backgroundColor: WoodTheme.screenBg,
      body: Stack(
        children: [
          SafeArea(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Column(
                    children: [
                      // Top HUD bar matching screenshot
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          WoodenIconButton(
                            icon: Icons.pause_rounded,
                            tooltip: 'Pause',
                            onTap: _showPauseDialog,
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              WoodenBadge(
                                text: widget.isDailyChallenge
                                    ? 'Daily Challenge'
                                    : 'Level ${_controller.currentLevel.number}',
                                fontSize: widget.isDailyChallenge ? 18 : 21,
                              ),
                              const SizedBox(height: 3),
                              Text(
                                difficulty,
                                style: const TextStyle(
                                  color: WoodTheme.border,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                          WoodenIconButton(
                            icon: Icons.replay_rounded,
                            tooltip: 'Restart',
                            onTap: _restart,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      // Timer progress bar
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 34),
                        child: WoodenTimerBar(
                          remainingSeconds: _controller.remainingSeconds,
                          totalSeconds: _controller.currentLevel.timeLimitSeconds,
                          freezeSeconds: _controller.freezeSecondsRemaining,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEBD4A7),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: WoodTheme.border,
                                width: 1.5,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.monetization_on_rounded,
                                    color: Color(0xFFFFA000), size: 15),
                                const SizedBox(width: 4),
                                Text(
                                  '${widget.progress.coins}',
                                  style: const TextStyle(
                                    color: WoodTheme.textDark,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                const Icon(Icons.diamond_rounded,
                                    color: Color(0xFFAB47BC), size: 14),
                                const SizedBox(width: 4),
                                Text(
                                  '${widget.progress.gems}',
                                  style: const TextStyle(
                                    color: WoodTheme.textDark,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (_controller.isRemoveScrewMode) ...[
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFECB3),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: const Color(0xFFE53935),
                              width: 1.8,
                            ),
                          ),
                          child: const Text(
                            'Tap any screw to remove it! (Tap button to cancel)',
                            style: TextStyle(
                              color: Color(0xFFB71C1C),
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      // Main wooden puzzle board
                      Expanded(
                        child: Center(
                          child: AspectRatio(
                            aspectRatio: ScrewPuzzleController.boardWidth /
                                ScrewPuzzleController.boardHeight,
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                return Listener(
                                  behavior: HitTestBehavior.opaque,
                                  onPointerDown: (e) => _controller.onPointerDown(
                                    _toVirtualPos(e.localPosition, constraints),
                                  ),
                                  onPointerMove: (e) => _controller.onPointerMove(
                                    _toVirtualPos(e.localPosition, constraints),
                                  ),
                                  onPointerUp: (e) => _controller.onPointerUp(
                                    _toVirtualPos(e.localPosition, constraints),
                                  ),
                                  onPointerCancel: (_) =>
                                      _controller.onPointerCancel(),
                                  child: CustomPaint(
                                    size: Size(
                                      constraints.maxWidth,
                                      constraints.maxHeight,
                                    ),
                                    painter: BoardPainter(
                                      controller: _controller,
                                      boardSkin: boardSkinById(
                                        widget.progress.selectedBoardSkin,
                                      ),
                                      screwSkin: screwSkinById(
                                        widget.progress.selectedScrewSkin,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      // Bottom action & booster toolbar
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          WoodenIconButton(
                            icon: Icons.undo_rounded,
                            size: 44,
                            tooltip: 'Undo',
                            badge: _controller.undoStack.isNotEmpty
                                ? '${_controller.undoStack.length}'
                                : null,
                            onTap: _controller.canUndo ? _controller.undo : null,
                          ),
                          WoodenIconButton(
                            icon: Icons.add_circle_outline_rounded,
                            size: 44,
                            tooltip: 'Drill Extra Hole (40 Coins)',
                            badge: '40c',
                            onTap: (_controller.extraHolesDrilled < 2 &&
                                    widget.progress.coins >= 40)
                                ? () async {
                                    if (_controller.drillExtraHole()) {
                                      await widget.progress.spendCoins(40);
                                      if (mounted) setState(() {});
                                    }
                                  }
                                : null,
                          ),
                          WoodenIconButton(
                            icon: Icons.build_circle_outlined,
                            size: 44,
                            tooltip: 'Remove 1 Screw (2 Gems)',
                            badge: _controller.isRemoveScrewMode ? 'ON' : '2g',
                            onTap: (widget.progress.gems >= 2 ||
                                    _controller.isRemoveScrewMode)
                                ? () => _controller.toggleRemoveScrewMode()
                                : null,
                          ),
                          WoodenIconButton(
                            icon: Icons.ac_unit_rounded,
                            size: 44,
                            tooltip: 'Freeze Timer 20s (30 Coins)',
                            badge: '30c',
                            onTap: widget.progress.coins >= 30
                                ? () async {
                                    await widget.progress.spendCoins(30);
                                    _controller.activateFreeze(20.0);
                                    if (mounted) setState(() {});
                                  }
                                : null,
                          ),
                          WoodenIconButton(
                            icon: Icons.lightbulb_outline_rounded,
                            size: 44,
                            tooltip: 'Hint',
                            onTap: _controller.showHint,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
          if (_controller.isWon) const ConfettiOverlay(triggerKey: 1),
        ],
      ),
    );
  }
}
