import 'package:flutter_test/flutter_test.dart';
import 'package:screw_puzzle/game/achievements.dart';
import 'package:screw_puzzle/game/daily_tasks.dart';
import 'package:screw_puzzle/game/level_generator.dart';
import 'package:screw_puzzle/game/levels.dart';
import 'package:screw_puzzle/game/physics_engine.dart';
import 'package:screw_puzzle/game/skins.dart';
import 'package:screw_puzzle/game/worlds.dart';
import 'package:screw_puzzle/models/game_models.dart';
import 'package:screw_puzzle/services/progress_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Infinite level generator validation', () {
    test('levels 1..100 and high levels 150, 250, 500, 600, 1000, 5000 are valid', () {
      final levelsToCheck = <int>[
        for (var i = 1; i <= 100; i++) i,
        150,
        250,
        500,
        600,
        1000,
        5000,
      ];

      for (final n in levelsToCheck) {
        final level = getLevel(n);
        expect(level.number, n);
        expect(
          level.holes.map((h) => h.id).toSet().length,
          level.holes.length,
          reason: 'Level $n must have unique hole IDs',
        );

        // Deterministic output check for generated levels
        if (n > kLevels.length) {
          final again = getLevel(n);
          expect(again.title, level.title);
          expect(again.planks.length, level.planks.length);
          expect(again.holes.length, level.holes.length);
        }

        final ctrl = ScrewPuzzleController(level);
        final unblockedEmpty = ctrl.holes
            .where((h) => !h.hasScrew && !ctrl.isHoleBlocked(h))
            .length;
        expect(
          unblockedEmpty,
          greaterThanOrEqualTo(3),
          reason: 'Level $n (${level.title}) needs >= 3 unblocked empty holes',
        );

        final seenPinSets = <String>{};
        for (final p in ctrl.planks) {
          if (n > kLevels.length) {
            expect(
              p.attachedPins.length,
              inInclusiveRange(2, 3),
              reason: 'Level $n plank ${p.def.id} must have 2..3 pins',
            );
          } else {
            expect(
              p.attachedPins.length,
              greaterThanOrEqualTo(2),
              reason: 'Level $n plank ${p.def.id} must have >= 2 pins',
            );
          }
          final key = (p.def.initialHoleIds.toList()..sort()).join('|');
          expect(
            seenPinSets.add(key),
            isTrue,
            reason: 'Level $n has duplicate plank pin-set $key',
          );
        }
      }
    });

    test('difficulty scales up from early levels to late levels', () {
      final earlyAvg = [for (var i = 1; i <= 10; i++) getLevel(i).planks.length]
              .reduce((a, b) => a + b) /
          10.0;
      final lateAvg = [for (var i = 61; i <= 100; i++) getLevel(i).planks.length]
              .reduce((a, b) => a + b) /
          40.0;

      expect(lateAvg, greaterThan(earlyAvg));
    });
  });

  group('ScrewPuzzleController mechanics', () {
    test('selecting and moving a screw unpins plank and updates holes', () {
      final ctrl = ScrewPuzzleController(kLevels[0]);
      final src = ctrl.holeById('a1')!;
      final dst = ctrl.holeById('t1')!;

      expect(src.hasScrew, isTrue);
      expect(dst.hasScrew, isFalse);

      ctrl.onBoardTap(src.pos);
      expect(ctrl.selectedHoleId, 'a1');

      ctrl.onBoardTap(dst.pos);
      expect(src.hasScrew, isFalse);
      expect(ctrl.movesCount, 1);

      for (var i = 0; i < 15; i++) {
        ctrl.tick(0.02);
      }
      expect(dst.hasScrew, isTrue);
    });

    test('1-pin plank swings under gravity', () {
      final ctrl = ScrewPuzzleController(kLevels[0]);
      final p1 = ctrl.planks.first;
      final initialAngle = p1.angle;

      ctrl.onBoardTap(ctrl.holeById('a1')!.pos);
      ctrl.onBoardTap(ctrl.holeById('t1')!.pos);
      expect(p1.attachedPins.length, 1);

      for (var i = 0; i < 20; i++) {
        ctrl.tick(0.02);
      }
      expect(p1.angle, isNot(equals(initialAngle)));
    });

    test('removing all pins drops planks and triggers win', () {
      final ctrl = ScrewPuzzleController(kLevels[0]);

      ctrl.onBoardTap(ctrl.holeById('a1')!.pos);
      ctrl.onBoardTap(ctrl.holeById('t1')!.pos);
      for (var i = 0; i < 15; i++) {
        ctrl.tick(0.02);
      }
      ctrl.onBoardTap(ctrl.holeById('a2')!.pos);
      ctrl.onBoardTap(ctrl.holeById('t2')!.pos);
      for (var i = 0; i < 15; i++) {
        ctrl.tick(0.02);
      }

      ctrl.onBoardTap(ctrl.holeById('b1')!.pos);
      ctrl.onBoardTap(ctrl.holeById('t3')!.pos);
      for (var i = 0; i < 15; i++) {
        ctrl.tick(0.02);
      }
      ctrl.onBoardTap(ctrl.holeById('b2')!.pos);
      ctrl.onBoardTap(ctrl.holeById('a1')!.pos);

      for (var i = 0; i < 120; i++) {
        ctrl.tick(0.02);
      }
      expect(ctrl.isWon, isTrue);
      expect(ctrl.earnedStars, greaterThanOrEqualTo(1));
    });

    test('undo restores previous screw and plank state', () {
      final ctrl = ScrewPuzzleController(kLevels[0]);
      final src = ctrl.holeById('a1')!;
      final dst = ctrl.holeById('t1')!;

      ctrl.onBoardTap(src.pos);
      ctrl.onBoardTap(dst.pos);
      for (var i = 0; i < 15; i++) {
        ctrl.tick(0.02);
      }
      expect(src.hasScrew, isFalse);
      expect(dst.hasScrew, isTrue);

      ctrl.undo();
      expect(src.hasScrew, isTrue);
      expect(dst.hasScrew, isFalse);
      expect(ctrl.planks.first.attachedPins.length, 2);
    });
  });

  group('Worlds & ProgressService rewards', () {
    test('worldNumberForLevel and getWorld map levels to 15-level worlds', () {
      final w1 = getWorld(1);
      expect(w1.name, 'SUNNY MEADOWS');
      expect(w1.startLevel, 1);
      expect(w1.endLevel, 15);
      expect(worldNumberForLevel(1), 1);
      expect(worldNumberForLevel(15), 1);
      expect(worldNumberForLevel(16), 2);
      expect(worldNumberForLevel(50), 4);
    });

    test('recordWin awards coins, unlocks next level, and triggers milestone chest', () async {
      final p = ProgressService();
      final startCoins = p.coins;
      final r = await p.recordWin(1, 3);
      expect(r.coinsEarned, 55); // 25 + 3 * 10
      expect(p.coins, startCoins + 55);
      expect(p.highestUnlockedLevel, 2);

      // Reach level 10 milestone
      for (var l = 2; l <= 10; l++) {
        await p.recordWin(l, 2);
      }
      expect(p.canClaimMilestone, isTrue);
      final chest = await p.claimMilestoneChest();
      expect(chest, isNotNull);
      expect(chest!.coins, 150);
      expect(chest.gems, 5);
    });

    test('buying skins deducts gems and equips them', () async {
      final p = ProgressService();
      final walnut = boardSkinById('walnut');
      final startGems = p.gems;
      final ok = await p.buyOrSelectBoardSkin(walnut);
      expect(ok, isTrue);
      expect(p.gems, startGems - walnut.gemCost);
      expect(p.selectedBoardSkin, 'walnut');
      expect(p.unlockedBoardSkins.contains('walnut'), isTrue);
    });

    test('daily reward claims once per day', () async {
      final p = ProgressService();
      expect(p.canClaimDailyReward, isTrue);
      final r = await p.claimDailyReward();
      expect(r, isNotNull);
      expect(r!.day, 1);
      expect(r.coins, 50);
      expect(p.canClaimDailyReward, isFalse);
    });
  });

  group('Boosters & Key/Lock mechanics', () {
    test('drillExtraHole adds an empty hole and freeze pauses timer', () {
      final ctrl = ScrewPuzzleController(kLevels[0]);
      final initialCount = ctrl.holes.length;
      expect(ctrl.drillExtraHole(), isTrue);
      expect(ctrl.holes.length, initialCount + 1);

      final t0 = ctrl.remainingSeconds;
      ctrl.activateFreeze(20.0);
      for (var i = 0; i < 10; i++) {
        ctrl.tick(0.02);
      }
      expect(ctrl.remainingSeconds, equals(t0));
      expect(ctrl.freezeSecondsRemaining, lessThan(20.0));
    });

    test('remove screw mode removes tapped screw permanently', () {
      final ctrl = ScrewPuzzleController(kLevels[0]);
      final h = ctrl.holeById('a1')!;
      expect(h.hasScrew, isTrue);

      ctrl.toggleRemoveScrewMode();
      expect(ctrl.isRemoveScrewMode, isTrue);

      ctrl.onBoardTap(h.pos);
      expect(h.hasScrew, isFalse);
      expect(ctrl.isRemoveScrewMode, isFalse);
    });

    test('ice screw requires 2 taps before it can be selected', () {
      final ctrl = ScrewPuzzleController(kLevels[0]);
      final h = ctrl.holeById('a1')!;
      h.iceHits = 2;

      ctrl.onBoardTap(h.pos);
      expect(h.iceHits, 1);
      expect(ctrl.selectedHoleId, isNull);

      ctrl.onBoardTap(h.pos);
      expect(h.iceHits, 0);
      expect(ctrl.selectedHoleId, isNull);

      ctrl.onBoardTap(h.pos);
      expect(ctrl.selectedHoleId, 'a1');
    });

    test('bomb screw explodes when countdown reaches zero', () {
      final ctrl = ScrewPuzzleController(kLevels[0]);
      final bomb = ctrl.holeById('b1')!;
      bomb.bombMovesLeft = 1;

      ctrl.onBoardTap(ctrl.holeById('a1')!.pos);
      ctrl.onBoardTap(ctrl.holeById('t1')!.pos);

      expect(ctrl.isLost, isTrue);
      expect(ctrl.lostByBomb, isTrue);
    });

    test('daily challenge generator is deterministic and solvable', () {
      final d = DateTime(2026, 12, 30);
      final l1 = getDailyChallengeLevel(d);
      final l2 = getDailyChallengeLevel(d);
      expect(l1.title, 'Daily Challenge');
      expect(l1.planks.length, l2.planks.length);
      final ctrl = ScrewPuzzleController(l1);
      final unblockedEmpty = ctrl.holes
          .where((h) => !h.hasScrew && !ctrl.isHoleBlocked(h))
          .length;
      expect(unblockedEmpty, greaterThanOrEqualTo(3));
    });

    test('achievements become claimable and award gems', () async {
      final p = ProgressService();
      await p.recordWin(1, 3);
      final firstSteps = kAchievements.firstWhere((a) => a.id == 'first_win');
      expect(p.claimableAchievementCount, greaterThanOrEqualTo(1));
      final startGems = p.gems;
      final reward = await p.claimAchievement(firstSteps);
      expect(reward, firstSteps.gemReward);
      expect(p.gems, startGems + firstSteps.gemReward);
    });

    test('generated levels 11..100 have zero pass-through planks and 4 top holes', () {
      for (var n = 11; n <= 100; n++) {
        final lvl = getLevel(n);
        final ctrl = ScrewPuzzleController(lvl);
        final topCount = lvl.holes.where((h) => !h.hasScrew).length;
        expect(topCount, 4, reason: 'Level $n should reserve 4 top holes');
        for (final p in ctrl.planks) {
          expect(
            p.attachedPins.length,
            inInclusiveRange(2, 3),
            reason: 'Level $n plank ${p.def.id} must have 2..3 pins',
          );
        }
      }
    });

    test('drag-and-drop moves screw to empty hole cleanly', () {
      final ctrl = ScrewPuzzleController(kLevels[0]);
      final src = ctrl.holeById('a1')!;
      final dst = ctrl.holeById('t1')!;

      ctrl.onPointerDown(src.pos);
      expect(ctrl.selectedHoleId, 'a1');
      // Small jitter (< 14px) should NOT enter drag mode
      ctrl.onPointerMove(src.pos + const Offset(5, 5));
      expect(ctrl.dragVirtualPos, isNull);
      // Intentional drag (> 14px) enters drag mode and drops cleanly
      ctrl.onPointerMove(dst.pos);
      expect(ctrl.dragVirtualPos, dst.pos);
      ctrl.onPointerUp(dst.pos);
      expect(src.hasScrew, isFalse);
      expect(ctrl.dragVirtualPos, isNull);
    });

    test('rapid consecutive taps fast-complete in-flight transfers', () {
      final ctrl = ScrewPuzzleController(kLevels[0]);
      ctrl.onPointerDown(ctrl.holeById('a1')!.pos);
      ctrl.onPointerDown(ctrl.holeById('t1')!.pos);
      // Immediately start next tap without waiting for transfer animation
      ctrl.onPointerDown(ctrl.holeById('a2')!.pos);
      expect(ctrl.holeById('t1')!.hasScrew, isTrue);
      expect(ctrl.selectedHoleId, 'a2');
    });

    test('Level 11 top-right screw moves cleanly to top-right empty hole', () {
      final ctrl = ScrewPuzzleController(getLevel(11));
      final src = ctrl.holes.firstWhere(
        (h) => h.hasScrew && (h.pos - const Offset(290, 154)).distance < 5,
      );
      final dst = ctrl.holes.firstWhere(
        (h) => !h.hasScrew && (h.pos - const Offset(284, 52)).distance < 5,
      );

      ctrl.onPointerDown(src.pos);
      expect(ctrl.selectedHoleId, src.id);
      ctrl.onPointerUp(src.pos);

      ctrl.onPointerDown(dst.pos);
      ctrl.onPointerUp(dst.pos);
      for (var i = 0; i < 15; i++) {
        ctrl.tick(0.02);
      }

      expect(src.hasScrew, isFalse);
      expect(dst.hasScrew, isTrue);
    });

    test('daily tasks rotate across consecutive days', () {
      final d1 = getDailyTasksForDate(DateTime(2026, 12, 31));
      final d2 = getDailyTasksForDate(DateTime(2027, 1, 1));
      expect(d1.length, 3);
      expect(d2.length, 3);
      expect(d1.map((t) => t.id).toSet().length, 3);
      expect(
        d1.map((t) => t.id).join(','),
        isNot(equals(d2.map((t) => t.id).join(','))),
      );

      final c1 = getDailyChallengeLevel(DateTime(2026, 12, 31));
      final c2 = getDailyChallengeLevel(DateTime(2027, 1, 1));
      expect(c1.planks.length != c2.planks.length || c1.holes.length != c2.holes.length, isTrue);
    });

    test('smart hint sets both source screw and empty target hole', () {
      final ctrl = ScrewPuzzleController(kLevels[0]);
      ctrl.showHint();
      expect(ctrl.hintHoleId, isNotNull);
      expect(ctrl.hintTargetHoleId, isNotNull);
      expect(ctrl.holeById(ctrl.hintTargetHoleId!)!.hasScrew, isFalse);
    });

    test('World 2+ levels include varied PlankShape geometry', () {
      final shapes = <PlankShape>{};
      for (var n = 16; n <= 30; n++) {
        for (final p in getLevel(n).planks) {
          shapes.add(p.shape);
        }
      }
      expect(shapes.length, greaterThanOrEqualTo(2));
    });

    test('wood-on-wood collision blocks top plank on lower pinned plank', () {
      final ctrl = ScrewPuzzleController(kLevels[0]);
      final p1 = ctrl.planks[0]; // top plank (a1, a2)
      final p2 = ctrl.planks[1]; // lower plank (b1, b2)

      expect(p1.collisionGroup, equals(p2.collisionGroup));

      // Unscrew ONLY top plank p1 while p2 stays pinned below it
      ctrl.onPointerDown(ctrl.holeById('a1')!.pos);
      ctrl.onPointerDown(ctrl.holeById('t1')!.pos);
      for (var i = 0; i < 10; i++) {
        ctrl.tick(0.02);
      }
      ctrl.onPointerDown(ctrl.holeById('a2')!.pos);
      ctrl.onPointerDown(ctrl.holeById('t2')!.pos);

      for (var i = 0; i < 60; i++) {
        ctrl.tick(0.02);
      }

      // p1 should be resting on p2 instead of passing straight through
      expect(p1.removed, isFalse);
      expect(p1.center.dy, lessThan(p2.center.dy));
    });
  });
}
