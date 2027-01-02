import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/game_models.dart';
import '../services/sound_service.dart';

/// Core physics and game state controller for Screw Puzzle.
///
/// Uses a fixed virtual board coordinate system (360 x 480) so hit-testing,
/// alignment, and pendulum physics behave identically on every screen size.
class ScrewPuzzleController extends ChangeNotifier {
  static const double boardWidth = 360.0;
  static const double boardHeight = 480.0;
  static const double holeRadius = 15.0;
  static const double screwTapRadius = 26.0;
  static const double gravity = 1350.0;
  static const double _transferDuration = 0.12;

  final SoundService? sound;
  bool hapticsEnabled;

  /// Optional callback invoked right when a screw is permanently removed via booster.
  void Function()? onScrewRemovedByBooster;

  late LevelDef currentLevel;
  late List<BoardHole> holes;
  late List<PlankState> planks;

  String? selectedHoleId;
  double selectedLiftProgress = 0.0;
  Offset? dragVirtualPos;
  Offset? _pointerDownPos;
  bool _isDragging = false;
  ScrewTransferAnim? activeTransfer;

  String? blockedHoleId;
  double blockedShakeTimer = 0.0;

  String? hintHoleId;
  String? hintTargetHoleId;
  double hintTimer = 0.0;

  // Booster states
  double freezeSecondsRemaining = 0.0;
  bool isRemoveScrewMode = false;
  int extraHolesDrilled = 0;

  final List<SparkleParticle> particles = [];
  final List<FloatingPopup> popups = [];
  final List<MoveSnapshot> undoStack = [];

  double screenShakeTimer = 0.0;
  int comboCount = 0;
  double comboWindowTimer = 0.0;
  bool lostByBomb = false;
  double _woodHitCooldown = 0.0;

  double remainingSeconds = 60.0;
  bool isPaused = false;
  bool isWon = false;
  bool isLost = false;
  int movesCount = 0;
  int planksDropped = 0;
  double elapsedTime = 0.0;

  final math.Random _rng = math.Random();

  ScrewPuzzleController(
    LevelDef initialLevel, {
    this.sound,
    this.hapticsEnabled = true,
  }) {
    loadLevel(initialLevel);
  }

  bool get canUndo =>
      undoStack.isNotEmpty && activeTransfer == null && !isWon && !isLost;

  int get totalPlanks => planks.length;

  /// Stars earned based on remaining time ratio (1 to 3 stars).
  int get earnedStars {
    if (!isWon) return 0;
    final ratio = remainingSeconds / currentLevel.timeLimitSeconds;
    if (ratio >= 0.50) return 3;
    if (ratio >= 0.20) return 2;
    return 1;
  }

  void loadLevel(LevelDef level) {
    currentLevel = level;
    holes = level.holes.map((h) => h.copyWith()).toList();
    planks = level.planks.map((p) => PlankState.fromDef(p)).toList();
    _assignCollisionGroups();
    _woodHitCooldown = 0.0;

    selectedHoleId = null;
    selectedLiftProgress = 0.0;
    dragVirtualPos = null;
    _pointerDownPos = null;
    _isDragging = false;
    activeTransfer = null;
    blockedHoleId = null;
    blockedShakeTimer = 0.0;
    hintHoleId = null;
    hintTargetHoleId = null;
    hintTimer = 0.0;
    freezeSecondsRemaining = 0.0;
    isRemoveScrewMode = false;
    extraHolesDrilled = 0;
    screenShakeTimer = 0.0;
    comboCount = 0;
    comboWindowTimer = 0.0;
    lostByBomb = false;
    particles.clear();
    popups.clear();
    undoStack.clear();

    remainingSeconds = level.timeLimitSeconds.toDouble();
    isPaused = false;
    isWon = false;
    isLost = false;
    movesCount = 0;
    planksDropped = 0;
    notifyListeners();
  }

  void restart() => loadLevel(currentLevel);

  void togglePause() {
    if (isWon || isLost) return;
    isPaused = !isPaused;
    notifyListeners();
  }

  void setPaused(bool paused) {
    if (isPaused == paused) return;
    isPaused = paused;
    notifyListeners();
  }

  BoardHole? holeById(String id) {
    for (final h in holes) {
      if (h.id == id) return h;
    }
    return null;
  }

  /// Booster 1: Drill an extra unobstructed empty hole along the top row.
  bool drillExtraHole() {
    if (isWon || isLost || extraHolesDrilled >= 2) return false;
    const candidates = [
      Offset(42, 52),
      Offset(318, 52),
      Offset(144, 52),
      Offset(216, 52),
    ];
    for (final pos in candidates) {
      final tooClose = holes.any((h) => (h.pos - pos).distance < 32.0);
      if (!tooClose) {
        extraHolesDrilled++;
        holes.add(
          BoardHole(
            id: 'extra_$extraHolesDrilled',
            pos: pos,
            hasScrew: false,
          ),
        );
        _spawnSparkles(pos, 10, const Color(0xFF81D4FA));
        sound?.playBooster();
        notifyListeners();
        return true;
      }
    }
    return false;
  }

  /// Booster 2: Toggle Remove-Screw mode (next tapped screw is permanently removed).
  void toggleRemoveScrewMode() {
    if (isWon || isLost) return;
    isRemoveScrewMode = !isRemoveScrewMode;
    if (isRemoveScrewMode) {
      selectedHoleId = null;
      selectedLiftProgress = 0.0;
    }
    notifyListeners();
  }

  /// Booster 3: Freeze the countdown timer for [seconds].
  void activateFreeze(double seconds) {
    if (isWon || isLost) return;
    freezeSecondsRemaining = math.max(freezeSecondsRemaining, seconds);
    sound?.playBooster();
    notifyListeners();
  }

  /// Returns true if [hole] is locked OR covered by solid wood of any active plank
  /// using exact rounded-capsule (stadium) geometry.
  bool isHoleBlocked(BoardHole hole) {
    if (hole.isLocked) return true;
    for (final plank in planks) {
      if (plank.removed || plank.attachedPins.isEmpty) continue;
      final cosA = math.cos(-plank.angle);
      final sinA = math.sin(-plank.angle);
      final dx = hole.pos.dx - plank.center.dx;
      final dy = hole.pos.dy - plank.center.dy;
      final lx = dx * cosA - dy * sinA;
      final ly = dx * sinA + dy * cosA;

      final halfSpan = math.max(0.0, (plank.def.length - plank.def.width) / 2.0);
      final cx = lx.clamp(-halfSpan, halfSpan);
      final dist = math.sqrt((lx - cx) * (lx - cx) + ly * ly);
      if (dist <= plank.def.width / 2.0 + 1.0) {
        var aligned = false;
        for (final hx in plank.def.localHoleX) {
          final distSq = (lx - hx) * (lx - hx) + ly * ly;
          if (distSq <= 13.5 * 13.5) {
            aligned = true;
            break;
          }
        }
        if (!aligned) {
          return true;
        }
      }
    }
    return false;
  }

  /// Unified pointer-down handler: fast-completes any in-flight transfer so
  /// rapid taps are never dropped.
  void onPointerDown(Offset virtualPos) {
    _pointerDownPos = virtualPos;
    _isDragging = false;
    if (activeTransfer != null) {
      _completeActiveTransfer();
    }
    onBoardTap(virtualPos);
  }

  /// Tracks finger position while dragging a selected screw (after 14px threshold
  /// so normal finger jitter during a tap never triggers an accidental drag).
  void onPointerMove(Offset virtualPos) {
    if (isPaused || isWon || isLost) return;
    if (selectedHoleId != null && _pointerDownPos != null) {
      if (!_isDragging && (virtualPos - _pointerDownPos!).distance > 14.0) {
        _isDragging = true;
      }
      if (_isDragging) {
        dragVirtualPos = virtualPos;
        notifyListeners();
      }
    }
  }

  /// Drops a dragged screw onto the nearest empty hole if valid.
  void onPointerUp(Offset virtualPos) {
    final wasDragging = _isDragging && dragVirtualPos != null;
    final fromId = selectedHoleId;
    dragVirtualPos = null;
    _pointerDownPos = null;
    _isDragging = false;
    if (!wasDragging) return;
    if (fromId != null && !isPaused && !isWon && !isLost) {
      BoardHole? closest;
      double bestDist = screwTapRadius;
      for (final h in holes) {
        final d = (h.pos - virtualPos).distance;
        if (d < bestDist) {
          bestDist = d;
          closest = h;
        }
      }
      if (closest != null && !closest.hasScrew && closest.id != fromId) {
        if (isHoleBlocked(closest)) {
          blockedHoleId = closest.id;
          blockedShakeTimer = 0.45;
          sound?.playBlocked();
          if (hapticsEnabled) HapticFeedback.vibrate();
        } else {
          _executeMove(fromId, closest);
          return;
        }
      }
    }
    notifyListeners();
  }

  void onPointerCancel() {
    if (dragVirtualPos != null || _pointerDownPos != null || _isDragging) {
      dragVirtualPos = null;
      _pointerDownPos = null;
      _isDragging = false;
      notifyListeners();
    }
  }

  void _completeActiveTransfer() {
    final transfer = activeTransfer;
    if (transfer == null) return;
    final target = holeById(transfer.targetHoleId);
    if (target != null) {
      target.hasScrew = true;
      for (final plank in planks) {
        if (plank.removed || plank.attachedPins.length < 2) continue;
        final cosA = math.cos(-plank.angle);
        final sinA = math.sin(-plank.angle);
        final dx = target.pos.dx - plank.center.dx;
        final dy = target.pos.dy - plank.center.dy;
        final lx = dx * cosA - dy * sinA;
        final ly = dx * sinA + dy * cosA;
        for (final hx in plank.def.localHoleX) {
          final distSq = (lx - hx) * (lx - hx) + ly * ly;
          if (distSq <= 10.5 * 10.5) {
            plank.attachedPins[target.id] = hx;
            break;
          }
        }
      }
      _spawnSparkles(target.pos, 6, const Color(0xFFFFF176));
    }
    activeTransfer = null;
  }

  /// Handles a tap in virtual board coordinates (360 x 480).
  void onBoardTap(Offset virtualPos) {
    if (isPaused || isWon || isLost || activeTransfer != null) return;

    BoardHole? closest;
    double bestDist = screwTapRadius;
    for (final h in holes) {
      final d = (h.pos - virtualPos).distance;
      if (d < bestDist) {
        bestDist = d;
        closest = h;
      }
    }
    if (closest == null) return;

    // Remove-Screw booster mode
    if (isRemoveScrewMode && closest.hasScrew) {
      _removeScrewPermanently(closest);
      return;
    }

    if (closest.hasScrew) {
      // Ice screw requires tapping twice to shatter ice before unscrewing.
      if (closest.iceHits > 0) {
        closest.iceHits--;
        _spawnSparkles(closest.pos, 10, const Color(0xFF81D4FA));
        _spawnPopup(
          closest.pos + const Offset(0, -18),
          closest.iceHits == 0 ? 'ICE BROKEN!' : 'CRACK!',
          const Color(0xFF4FC3F7),
        );
        sound?.playBlocked();
        notifyListeners();
        return;
      }

      if (selectedHoleId == closest.id) {
        selectedHoleId = null;
        selectedLiftProgress = 0.0;
      } else {
        selectedHoleId = closest.id;
        selectedLiftProgress = 0.0;
        hintHoleId = null;
        hintTimer = 0.0;
        sound?.playUnscrew();
      }
      notifyListeners();
      return;
    }

    // Tapped an empty hole
    if (selectedHoleId == null) return;

    if (isHoleBlocked(closest)) {
      blockedHoleId = closest.id;
      blockedShakeTimer = 0.45;
      sound?.playBlocked();
      if (hapticsEnabled) HapticFeedback.vibrate();
      notifyListeners();
      return;
    }

    _executeMove(selectedHoleId!, closest);
  }

  void _removeScrewPermanently(BoardHole hole) {
    undoStack.add(
      MoveSnapshot(
        holeScrews: {for (final h in holes) h.id: h.hasScrew},
        holeLocked: {for (final h in holes) h.id: h.isLocked},
        holeIce: {for (final h in holes) h.id: h.iceHits},
        holeBombs: {for (final h in holes) h.id: h.bombMovesLeft},
        planks: planks.map((p) => p.clone()).toList(),
      ),
    );
    _unpinFromAllPlanks(hole.id);
    hole.hasScrew = false;
    hole.bombMovesLeft = null;
    hole.iceHits = 0;
    isRemoveScrewMode = false;
    movesCount++;
    _spawnSparkles(hole.pos, 14, const Color(0xFFFFAB91));
    sound?.playBooster();
    onScrewRemovedByBooster?.call();
    notifyListeners();
  }

  void _unpinFromAllPlanks(String holeId) {
    for (final plank in planks) {
      if (plank.removed) continue;
      final hadPin = plank.attachedPins.remove(holeId) != null;
      if (hadPin && plank.attachedPins.length == 1) {
        final pinEntry = plank.attachedPins.entries.first;
        final localX = pinEntry.value;
        final rx = -localX * math.cos(plank.angle);
        if (rx.abs() < 4.0) {
          plank.omega = (_rng.nextBool() ? 1.0 : -1.0) * 0.45;
        }
      }
    }
  }

  void _executeMove(String fromHoleId, BoardHole targetHole) {
    final fromHole = holeById(fromHoleId);
    if (fromHole == null || !fromHole.hasScrew || targetHole.hasScrew) return;

    undoStack.add(
      MoveSnapshot(
        holeScrews: {for (final h in holes) h.id: h.hasScrew},
        holeLocked: {for (final h in holes) h.id: h.isLocked},
        holeIce: {for (final h in holes) h.id: h.iceHits},
        holeBombs: {for (final h in holes) h.id: h.bombMovesLeft},
        planks: planks.map((p) => p.clone()).toList(),
      ),
    );

    if (fromHole.bombMovesLeft != null) {
      fromHole.bombMovesLeft = null;
      _spawnPopup(
        fromHole.pos + const Offset(0, -22),
        'DEFUSED!',
        const Color(0xFF66BB6A),
      );
    }

    _unpinFromAllPlanks(fromHoleId);

    fromHole.hasScrew = false;
    movesCount++;
    hintHoleId = null;
    hintTargetHoleId = null;
    hintTimer = 0.0;
    _spawnSparkles(fromHole.pos, 8, const Color(0xFFFFD54F));

    // Tick down any remaining active Bomb Screws.
    for (final h in holes) {
      if (h.hasScrew && h.bombMovesLeft != null) {
        h.bombMovesLeft = h.bombMovesLeft! - 1;
        if (h.bombMovesLeft! <= 0) {
          isLost = true;
          lostByBomb = true;
          screenShakeTimer = 0.45;
          _spawnSparkles(h.pos, 22, const Color(0xFFE53935));
          _spawnPopup(
            h.pos + const Offset(0, -24),
            'BOOM!',
            const Color(0xFFE53935),
          );
          sound?.playLose();
        }
      }
    }

    activeTransfer = ScrewTransferAnim(
      from: fromHole.pos,
      to: targetHole.pos,
      targetHoleId: targetHole.id,
    );
    selectedHoleId = null;
    selectedLiftProgress = 0.0;
    sound?.playScrewIn();
    notifyListeners();
  }

  /// Restores the board to the state before the last move.
  void undo() {
    if (!canUndo) return;
    final snap = undoStack.removeLast();
    for (final h in holes) {
      h.hasScrew = snap.holeScrews[h.id] ?? false;
      h.isLocked = snap.holeLocked[h.id] ?? false;
      h.iceHits = snap.holeIce[h.id] ?? 0;
      h.bombMovesLeft = snap.holeBombs[h.id];
    }
    planks = snap.planks.map((p) => p.clone()).toList();
    planksDropped = planks.where((p) => p.removed).length;
    selectedHoleId = null;
    selectedLiftProgress = 0.0;
    dragVirtualPos = null;
    _pointerDownPos = null;
    _isDragging = false;
    activeTransfer = null;
    blockedHoleId = null;
    blockedShakeTimer = 0.0;
    isRemoveScrewMode = false;
    notifyListeners();
  }

  /// Highlights a helpful screw on the plank with the fewest remaining pins.
  void showHint() {
    if (isPaused || isWon || isLost) return;
    PlankState? bestPlank;
    for (final p in planks) {
      if (p.removed || p.attachedPins.isEmpty) continue;
      if (bestPlank == null ||
          p.attachedPins.length < bestPlank.attachedPins.length) {
        bestPlank = p;
      }
    }
    if (bestPlank != null) {
      hintHoleId = bestPlank.attachedPins.keys.first;
      hintTargetHoleId = null;
      for (final h in holes) {
        if (!h.hasScrew && !isHoleBlocked(h)) {
          hintTargetHoleId = h.id;
          break;
        }
      }
      hintTimer = 2.6;
      notifyListeners();
    }
  }

  /// Advances animations, timer, and rigid-body plank physics.
  void tick(double rawDt) {
    final dt = rawDt.clamp(0.0, 0.033);
    if (dt <= 0) return;

    elapsedTime += dt;

    if (isPaused) return;

    var dirty = false;

    if (!isWon && !isLost) {
      if (freezeSecondsRemaining > 0) {
        freezeSecondsRemaining = math.max(0.0, freezeSecondsRemaining - dt);
        dirty = true;
      } else {
        remainingSeconds -= dt;
        if (remainingSeconds <= 0) {
          remainingSeconds = 0;
          isLost = true;
          sound?.playLose();
          dirty = true;
        }
      }
    }

    if (selectedHoleId != null && selectedLiftProgress < 1.0) {
      selectedLiftProgress = (selectedLiftProgress + dt * 7.0).clamp(0.0, 1.0);
      dirty = true;
    }

    if (blockedShakeTimer > 0) {
      blockedShakeTimer = math.max(0.0, blockedShakeTimer - dt);
      if (blockedShakeTimer == 0) blockedHoleId = null;
      dirty = true;
    }

    if (hintTimer > 0) {
      hintTimer = math.max(0.0, hintTimer - dt);
      if (hintTimer == 0) {
        hintHoleId = null;
        hintTargetHoleId = null;
      }
      dirty = true;
    }

    if (screenShakeTimer > 0) {
      screenShakeTimer = math.max(0.0, screenShakeTimer - dt);
      dirty = true;
    }

    if (comboWindowTimer > 0) {
      comboWindowTimer = math.max(0.0, comboWindowTimer - dt);
      if (comboWindowTimer == 0) comboCount = 0;
    }

    for (var i = popups.length - 1; i >= 0; i--) {
      final pop = popups[i];
      pop.life -= dt * 1.1;
      pop.pos = pop.pos + Offset(0, -42 * dt);
      if (pop.life <= 0) {
        popups.removeAt(i);
      }
      dirty = true;
    }

    // Advance active screw transfer animation.
    final transfer = activeTransfer;
    if (transfer != null) {
      transfer.progress += dt / _transferDuration;
      if (transfer.progress >= 1.0) {
        _completeActiveTransfer();
      }
      dirty = true;
    }

    // Update particles.
    for (var i = particles.length - 1; i >= 0; i--) {
      final p = particles[i];
      p.life -= dt * 2.2;
      if (p.life <= 0) {
        particles.removeAt(i);
      } else {
        p.pos = p.pos + p.vel * dt;
        p.vel = Offset(p.vel.dx * 0.96, p.vel.dy + 220 * dt);
      }
      dirty = true;
    }

    if (_woodHitCooldown > 0) {
      _woodHitCooldown = math.max(0.0, _woodHitCooldown - dt);
    }

    // Advance plank physics in 3 sub-steps for crisp, stable collisions.
    const subSteps = 3;
    final subDt = dt / subSteps;
    for (var s = 0; s < subSteps; s++) {
      if (_stepPlankPhysics(subDt)) {
        dirty = true;
      }
    }

    // Check off-board removal (bottom or left/right sides).
    for (final plank in planks) {
      if (plank.removed || plank.attachedPins.isNotEmpty) continue;
      if (plank.center.dy > boardHeight + 140 ||
          plank.center.dx < -150 ||
          plank.center.dx > boardWidth + 150) {
        plank.removed = true;
        planksDropped++;
        comboCount++;
        comboWindowTimer = 2.4;
        screenShakeTimer = 0.16;
        _spawnSparkles(
          Offset(plank.center.dx.clamp(40, boardWidth - 40), boardHeight - 20),
          12,
          const Color(0xFFFFD54F),
        );
        if (comboCount >= 2) {
          _spawnPopup(
            const Offset(boardWidth / 2, 118),
            'COMBO x$comboCount!',
            const Color(0xFFFFCA28),
          );
        }
        if (plank.def.hasKey) {
          for (final h in holes) {
            if (h.isLocked) {
              h.isLocked = false;
              _spawnSparkles(h.pos, 14, const Color(0xFFFFF176));
              _spawnPopup(
                h.pos + const Offset(0, -20),
                'UNLOCKED!',
                const Color(0xFFFFD54F),
              );
            }
          }
          sound?.playChest();
        }
        dirty = true;
      }
    }

    // Check win condition.
    if (!isWon && planks.isNotEmpty && planks.every((p) => p.removed)) {
      isWon = true;
      sound?.playWin();
      dirty = true;
    }

    if (dirty || !isWon && !isLost) {
      notifyListeners();
    }
  }

  /// Assigns greedy graph-coloring collision groups so initially overlapping
  /// planks never explode at spawn, while non-overlapping planks collide solidly.
  void _assignCollisionGroups() {
    for (var i = 0; i < planks.length; i++) {
      final a = planks[i];
      var group = 0;
      while (true) {
        var overlaps = false;
        for (var j = 0; j < i; j++) {
          final b = planks[j];
          if (b.collisionGroup != group) continue;
          if (_planksOverlap(a, b, margin: -1.5)) {
            overlaps = true;
            break;
          }
        }
        if (!overlaps) {
          a.collisionGroup = group;
          break;
        }
        group++;
      }
    }
  }

  ({Offset p1, Offset p2, double radius}) _capsuleOf(PlankState p) {
    final halfSpan = math.max(0.0, (p.def.length - p.def.width) / 2.0);
    final cosA = math.cos(p.angle);
    final sinA = math.sin(p.angle);
    final d = Offset(halfSpan * cosA, halfSpan * sinA);
    return (
      p1: p.center - d,
      p2: p.center + d,
      radius: p.def.width / 2.0,
    );
  }

  bool _planksOverlap(PlankState a, PlankState b, {double margin = 0.0}) {
    final cA = _capsuleOf(a);
    final cB = _capsuleOf(b);
    final cp = _closestPointsOnSegments(cA.p1, cA.p2, cB.p1, cB.p2);
    final dist = (cp.pA - cp.pB).distance;
    return dist < cA.radius + cB.radius + margin;
  }

  bool _stepPlankPhysics(double subDt) {
    var moved = false;

    for (final plank in planks) {
      if (plank.removed) continue;

      if (plank.attachedPins.length >= 2) {
        plank.vx = 0;
        plank.vy = 0;
        plank.omega = 0;
      } else if (plank.attachedPins.length == 1) {
        final entry = plank.attachedPins.entries.first;
        final pinHole = holeById(entry.key);
        if (pinHole != null) {
          final localX = entry.value;
          final cosA = math.cos(plank.angle);
          final rX = -localX * cosA;
          final len = plank.def.length;
          final wid = plank.def.width;
          final inertia = (len * len + wid * wid) / 12.0 + localX * localX;
          final torque = gravity * rX;
          final alpha = torque / inertia;

          plank.omega = (plank.omega + alpha * subDt) * math.exp(-2.4 * subDt);
          plank.angle += plank.omega * subDt;

          final newCos = math.cos(plank.angle);
          final newSin = math.sin(plank.angle);
          plank.center = Offset(
            pinHole.pos.dx - localX * newCos,
            pinHole.pos.dy - localX * newSin,
          );

          // Collide swinging 1-pin plank against same-group planks.
          for (final other in planks) {
            if (other == plank ||
                other.removed ||
                other.collisionGroup != plank.collisionGroup) {
              continue;
            }
            final cA = _capsuleOf(plank);
            final cB = _capsuleOf(other);
            final cp = _closestPointsOnSegments(cA.p1, cA.p2, cB.p1, cB.p2);
            final diff = cp.pA - cp.pB;
            final dist = diff.distance;
            final minDist = cA.radius + cB.radius;
            if (dist < minDist) {
              final n = dist > 0.001
                  ? Offset(diff.dx / dist, diff.dy / dist)
                  : const Offset(0, -1);
              final pen = minDist - dist;
              final rPin = cp.pA - pinHole.pos;
              final cross = rPin.dx * n.dy - rPin.dy * n.dx;
              final dTheta =
                  (cross.abs() > 1.0 ? (pen / cross).clamp(-0.18, 0.18) : 0.0);
              plank.angle += dTheta;
              plank.omega *= -0.20;
              final c2 = math.cos(plank.angle);
              final s2 = math.sin(plank.angle);
              plank.center = Offset(
                pinHole.pos.dx - localX * c2,
                pinHole.pos.dy - localX * s2,
              );
              moved = true;
            }
          }

          if (plank.omega.abs() > 0.002 || alpha.abs() > 0.01) {
            moved = true;
          }
        }
      } else {
        // Free-falling 0-pin plank with rigid-body collisions.
        plank.vy += gravity * subDt;
        plank.vx *= math.exp(-0.25 * subDt);
        plank.omega *= math.exp(-0.35 * subDt);
        plank.center = Offset(
          plank.center.dx + plank.vx * subDt,
          plank.center.dy + plank.vy * subDt,
        );
        plank.angle += plank.omega * subDt;
        moved = true;

        // 1) Wood-on-Wood collision against same-group planks.
        for (final other in planks) {
          if (other == plank ||
              other.removed ||
              other.collisionGroup != plank.collisionGroup) {
            continue;
          }
          _resolvePlankVsPlank(plank, other);
        }

        // 2) Screw-Peg collision against occupied screws not originally pinning this plank.
        for (final hole in holes) {
          if (!hole.hasScrew) continue;
          if (plank.def.initialHoleIds.contains(hole.id)) continue;
          _resolvePlankVsScrew(plank, hole.pos);
        }
      }
    }

    return moved;
  }

  void _resolvePlankVsPlank(PlankState a, PlankState b) {
    final cA = _capsuleOf(a);
    final cB = _capsuleOf(b);
    final cp = _closestPointsOnSegments(cA.p1, cA.p2, cB.p1, cB.p2);
    final diff = cp.pA - cp.pB;
    final dist = diff.distance;
    final minDist = cA.radius + cB.radius;
    if (dist >= minDist) return;

    final n = dist > 0.001
        ? Offset(diff.dx / dist, diff.dy / dist)
        : const Offset(0, -1);
    final pen = minDist - dist;
    final bStatic = b.attachedPins.isNotEmpty;

    if (bStatic) {
      a.center = a.center + n * pen;
    } else {
      a.center = a.center + n * (pen * 0.5);
      b.center = b.center - n * (pen * 0.5);
    }

    final rA = cp.pA - a.center;
    final vA = Offset(
      a.vx - a.omega * rA.dy,
      a.vy + a.omega * rA.dx,
    );
    final vn = vA.dx * n.dx + vA.dy * n.dy;
    if (vn >= 0) return;

    final len = a.def.length;
    final wid = a.def.width;
    final invI = 12.0 / (len * len + wid * wid);
    final rCrossN = rA.dx * n.dy - rA.dy * n.dx;
    final e = vn < -180 ? 0.25 : 0.05;
    final denom = (bStatic ? 1.0 : 2.0) + rCrossN * rCrossN * invI;
    final j = -(1.0 + e) * vn / denom;

    a.vx += j * n.dx;
    a.vy += j * n.dy;
    a.omega += j * rCrossN * invI;

    // Tangential sliding friction so angled hits glide off smoothly.
    final t = Offset(-n.dy, n.dx);
    final vt = vA.dx * t.dx + vA.dy * t.dy;
    const mu = 0.20;
    final jt = (-vt / denom).clamp(-mu * j, mu * j);
    a.vx += jt * t.dx;
    a.vy += jt * t.dy;

    if (!bStatic) {
      b.vx -= j * n.dx * 0.5;
      b.vy -= j * n.dy * 0.5;
    }

    if (vn < -160 && _woodHitCooldown <= 0) {
      _woodHitCooldown = 0.12;
      sound?.playWoodHit();
      _spawnSparkles(cp.pA, 4, const Color(0xFFE6C280));
    }
  }

  void _resolvePlankVsScrew(PlankState a, Offset screwPos) {
    final cA = _capsuleOf(a);
    final pA = _closestPointOnSegment(cA.p1, cA.p2, screwPos);
    final diff = pA - screwPos;
    final dist = diff.distance;
    const screwRadius = 11.0;
    final minDist = cA.radius + screwRadius;
    if (dist >= minDist) return;

    final n = dist > 0.001
        ? Offset(diff.dx / dist, diff.dy / dist)
        : const Offset(0, -1);
    final pen = minDist - dist;
    a.center = a.center + n * pen;

    final rA = pA - a.center;
    final vA = Offset(
      a.vx - a.omega * rA.dy,
      a.vy + a.omega * rA.dx,
    );
    final vn = vA.dx * n.dx + vA.dy * n.dy;
    if (vn >= 0) return;

    final len = a.def.length;
    final wid = a.def.width;
    final invI = 12.0 / (len * len + wid * wid);
    final rCrossN = rA.dx * n.dy - rA.dy * n.dx;
    final denom = 1.0 + rCrossN * rCrossN * invI;
    final j = -(1.0 + 0.22) * vn / denom;

    a.vx += j * n.dx;
    a.vy += j * n.dy;
    a.omega += j * rCrossN * invI;

    final t = Offset(-n.dy, n.dx);
    final vt = vA.dx * t.dx + vA.dy * t.dy;
    final jt = (-vt / denom).clamp(-0.12 * j, 0.12 * j);
    a.vx += jt * t.dx;
    a.vy += jt * t.dy;
  }

  Offset _closestPointOnSegment(Offset a, Offset b, Offset p) {
    final ab = b - a;
    final lenSq = ab.dx * ab.dx + ab.dy * ab.dy;
    if (lenSq < 1e-6) return a;
    final t = (((p.dx - a.dx) * ab.dx + (p.dy - a.dy) * ab.dy) / lenSq)
        .clamp(0.0, 1.0);
    return Offset(a.dx + ab.dx * t, a.dy + ab.dy * t);
  }

  ({Offset pA, Offset pB}) _closestPointsOnSegments(
    Offset a1,
    Offset a2,
    Offset b1,
    Offset b2,
  ) {
    final d1 = a2 - a1;
    final d2 = b2 - b1;
    final r = a1 - b1;
    final a = d1.dx * d1.dx + d1.dy * d1.dy;
    final e = d2.dx * d2.dx + d2.dy * d2.dy;
    final f = d2.dx * r.dx + d2.dy * r.dy;

    double s = 0.0;
    double t = 0.0;
    if (a <= 1e-6 && e <= 1e-6) {
      return (pA: a1, pB: b1);
    }
    if (a <= 1e-6) {
      t = (f / e).clamp(0.0, 1.0);
    } else {
      final c = d1.dx * r.dx + d1.dy * r.dy;
      if (e <= 1e-6) {
        s = (-c / a).clamp(0.0, 1.0);
      } else {
        final b = d1.dx * d2.dx + d1.dy * d2.dy;
        final denom = a * e - b * b;
        if (denom != 0.0) {
          s = ((b * f - c * e) / denom).clamp(0.0, 1.0);
        }
        t = (b * s + f) / e;
        if (t < 0.0) {
          t = 0.0;
          s = (-c / a).clamp(0.0, 1.0);
        } else if (t > 1.0) {
          t = 1.0;
          s = ((b - c) / a).clamp(0.0, 1.0);
        }
      }
    }
    return (
      pA: Offset(a1.dx + d1.dx * s, a1.dy + d1.dy * s),
      pB: Offset(b1.dx + d2.dx * t, b1.dy + d2.dy * t),
    );
  }

  void _spawnPopup(Offset pos, String text, Color color) {
    popups.add(FloatingPopup(pos: pos, text: text, color: color));
  }

  void _spawnSparkles(Offset origin, int count, Color color) {
    for (var i = 0; i < count; i++) {
      final angle = _rng.nextDouble() * math.pi * 2;
      final speed = 55 + _rng.nextDouble() * 120;
      particles.add(
        SparkleParticle(
          pos: origin,
          vel: Offset(math.cos(angle) * speed, math.sin(angle) * speed - 40),
          life: 0.75 + _rng.nextDouble() * 0.25,
          size: 3.0 + _rng.nextDouble() * 3.5,
          color: color,
        ),
      );
    }
  }
}
