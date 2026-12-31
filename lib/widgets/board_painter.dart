import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../game/physics_engine.dart';
import '../game/skins.dart';
import '../models/game_models.dart';

/// Renders the wooden backing board, holes, wood-grain planks, Phillips screws,
/// lifted screw animation, flying transfer screw, locked holes, key badges,
/// Level 1 tutorial hand, and sparkles.
class BoardPainter extends CustomPainter {
  final ScrewPuzzleController controller;
  final BoardSkin boardSkin;
  final ScrewSkin screwSkin;

  BoardPainter({
    required this.controller,
    this.boardSkin = const BoardSkin(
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
    this.screwSkin = const ScrewSkin(
      id: 'steel',
      name: 'Brushed Steel',
      gemCost: 0,
      capLight: Color(0xFFF6F8FA),
      capMid: Color(0xFFC0C7CE),
      capDark: Color(0xFF7E8791),
      rim: Color(0xFF424A52),
      slot: Color(0xFF3E454D),
    ),
  }) : super(repaint: controller);

  @override
  void paint(Canvas canvas, Size size) {
    final scaleX = size.width / ScrewPuzzleController.boardWidth;
    final scaleY = size.height / ScrewPuzzleController.boardHeight;
    final scale = math.min(scaleX, scaleY);
    final offsetX = (size.width - ScrewPuzzleController.boardWidth * scale) / 2;
    final offsetY = (size.height - ScrewPuzzleController.boardHeight * scale) / 2;

    canvas.save();
    var shakeX = 0.0;
    var shakeY = 0.0;
    if (controller.screenShakeTimer > 0) {
      final mag = controller.screenShakeTimer * 18.0;
      shakeX = math.sin(controller.elapsedTime * 75.0) * mag;
      shakeY = math.cos(controller.elapsedTime * 68.0) * mag * 0.6;
    }
    canvas.translate(offsetX + shakeX, offsetY + shakeY);
    canvas.scale(scale, scale);

    _drawBackingBoard(canvas);
    _drawBoardHoles(canvas);
    _drawPlanks(canvas);
    _drawScrews(canvas);
    _drawActiveTransfer(canvas);
    _drawParticles(canvas);
    _drawLevel1Tutorial(canvas);
    _drawHintArrow(canvas);
    _drawFloatingPopups(canvas);

    canvas.restore();
  }

  void _drawBackingBoard(Canvas canvas) {
    const rect = Rect.fromLTWH(
      0,
      0,
      ScrewPuzzleController.boardWidth,
      ScrewPuzzleController.boardHeight,
    );
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(14));

    canvas.drawRRect(
      rrect.shift(const Offset(0, 6)),
      Paint()
        ..color = const Color(0x403A200A)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );

    final basePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          boardSkin.gradStart,
          boardSkin.gradMid,
          boardSkin.gradEnd,
        ],
      ).createShader(rect);
    canvas.drawRRect(rrect, basePaint);

    canvas.save();
    canvas.clipRRect(rrect);
    final grainPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < 24; i++) {
      final baseX = i * 16.0 + 4;
      grainPaint.color = i.isEven ? boardSkin.grainDark : boardSkin.grainLight;
      grainPaint.strokeWidth = 2.0 + (i % 3) * 1.4;
      final path = Path()..moveTo(baseX, -10);
      for (double y = 0; y <= ScrewPuzzleController.boardHeight + 20; y += 60) {
        final wave = math.sin(y * 0.015 + i * 0.7) * 6.0;
        path.lineTo(baseX + wave, y);
      }
      canvas.drawPath(path, grainPaint);
    }

    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(2.5), const Radius.circular(12)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..color = const Color(0x44FFF4D4),
    );
    canvas.restore();

    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..color = boardSkin.border,
    );
  }

  void _drawBoardHoles(Canvas canvas) {
    final pulse = 0.5 + 0.5 * math.sin(controller.elapsedTime * 6.5);
    final hasSelection = controller.selectedHoleId != null;

    for (final hole in controller.holes) {
      var pos = hole.pos;
      final isBlockedFlash =
          controller.blockedHoleId == hole.id && controller.blockedShakeTimer > 0;
      if (isBlockedFlash) {
        pos = pos + Offset(math.sin(controller.blockedShakeTimer * 55) * 4.0, 0);
      }

      final r = ScrewPuzzleController.holeRadius;

      canvas.drawCircle(pos, r, Paint()..color = const Color(0xFFFFFDF8));
      canvas.drawCircle(
        pos + const Offset(0.5, 1.2),
        r - 1.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..color = const Color(0x38000000),
      );
      canvas.drawCircle(
        pos,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..color = const Color(0xFF5A3718),
      );

      if (hole.isLocked) {
        canvas.drawCircle(pos, r, Paint()..color = const Color(0x885A3410));
        canvas.drawArc(
          Rect.fromCenter(center: pos + const Offset(0, -4), width: 10, height: 10),
          math.pi,
          math.pi,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2
            ..color = const Color(0xFFFFD54F),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: pos + const Offset(0, 3), width: 14, height: 10),
            const Radius.circular(2.5),
          ),
          Paint()..color = const Color(0xFFFFCA28),
        );
      }

      if (hasSelection && !hole.hasScrew && !controller.isHoleBlocked(hole)) {
        canvas.drawCircle(
          pos,
          r + 4 + pulse * 3,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4
            ..color = Color.fromRGBO(76, 175, 80, 0.45 + pulse * 0.4),
        );
      }

      if (isBlockedFlash) {
        canvas.drawCircle(
          pos,
          r + 5,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.0
            ..color = const Color(0xFFE53935),
        );
      }
    }
  }

  void _drawPlanks(Canvas canvas) {
    final sorted = List<PlankState>.from(controller.planks)
      ..sort((a, b) => a.def.layer.compareTo(b.def.layer));

    for (final plank in sorted) {
      if (plank.removed) continue;
      _drawSinglePlank(canvas, plank);
    }
  }

  void _drawSinglePlank(Canvas canvas, PlankState plank) {
    final def = plank.def;
    final palette = _paletteFor(def.woodStyle);
    final rect = Rect.fromCenter(
      center: Offset.zero,
      width: def.length,
      height: def.width,
    );
    final cornerR = def.shape == PlankShape.plate
        ? 9.0
        : (def.shape == PlankShape.triangle ? 6.0 : def.width / 2);
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(cornerR));

    canvas.save();
    canvas.translate(plank.center.dx, plank.center.dy);
    canvas.rotate(plank.angle);

    canvas.drawRRect(
      rrect.shift(const Offset(1.5, 4.0)),
      Paint()
        ..color = const Color(0x42261204)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5),
    );

    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(0, -def.width / 2),
          Offset(0, def.width / 2),
          [palette.light, palette.mid, palette.dark],
          [0.0, 0.55, 1.0],
        ),
    );

    canvas.save();
    canvas.clipRRect(rrect);
    final grain = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = palette.grain;
    for (var i = -2; i <= 2; i++) {
      final yBase = i * (def.width / 6.2);
      final p = Path()..moveTo(-def.length / 2, yBase);
      p.quadraticBezierTo(
        -def.length / 6,
        yBase + (i.isEven ? 2.5 : -2.5),
        def.length / 2,
        yBase - 1.0,
      );
      canvas.drawPath(p, grain);
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        rect.deflate(2.0),
        Radius.circular(def.width / 2 - 2),
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = const Color(0x38FFFFFF),
    );
    canvas.restore();

    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..color = palette.border,
    );

    for (final hx in def.localHoleX) {
      final hCenter = Offset(hx, 0);
      canvas.drawCircle(hCenter, 12.5, Paint()..color = const Color(0x66000000));
      canvas.drawCircle(hCenter, 10.5, Paint()..color = const Color(0xFFFDFBF5));
      canvas.drawCircle(
        hCenter,
        10.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = palette.border,
      );
    }

    if (def.hasKey) {
      const kc = Offset.zero;
      canvas.drawCircle(kc, 12, Paint()..color = const Color(0xFF4E2A0B));
      canvas.drawCircle(kc, 10, Paint()..color = const Color(0xFFFFCA28));
      canvas.drawCircle(
        kc + const Offset(-3, 0),
        3.2,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..color = const Color(0xFF4E2A0B),
      );
      canvas.drawLine(
        kc + const Offset(0.5, 0),
        kc + const Offset(6, 0),
        Paint()
          ..strokeWidth = 2.0
          ..color = const Color(0xFF4E2A0B),
      );
      canvas.drawLine(
        kc + const Offset(4, 0),
        kc + const Offset(4, 3),
        Paint()
          ..strokeWidth = 1.6
          ..color = const Color(0xFF4E2A0B),
      );
    }

    canvas.restore();
  }

  void _drawScrews(Canvas canvas) {
    final pulse = 0.5 + 0.5 * math.sin(controller.elapsedTime * 7.0);

    for (final hole in controller.holes) {
      if (!hole.hasScrew) continue;
      final isSelected = controller.selectedHoleId == hole.id;
      final isHint = controller.hintHoleId == hole.id && controller.hintTimer > 0;

      if (isHint) {
        canvas.drawCircle(
          hole.pos,
          20 + pulse * 5,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.2
            ..color = Color.fromRGBO(255, 213, 79, 0.55 + pulse * 0.45),
        );
      }

      if (controller.isRemoveScrewMode) {
        canvas.drawCircle(
          hole.pos,
          18 + pulse * 3,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5
            ..color = Color.fromRGBO(229, 57, 53, 0.5 + pulse * 0.45),
        );
      }

      if (isSelected && controller.dragVirtualPos != null) {
        final dragPos = controller.dragVirtualPos!;
        canvas.drawCircle(
          dragPos,
          20.0,
          Paint()
            ..color = const Color(0x55FFE082)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
        );
        _drawPhillipsScrewHead(canvas, dragPos, 15.5, 0.2);
      } else if (isSelected) {
        _drawLiftedScrew(canvas, hole.pos, controller.selectedLiftProgress);
      } else {
        _drawPhillipsScrewHead(canvas, hole.pos, 13.5, 0.0);
      }

      // Ice screw overlay (2 hits to shatter)
      if (hole.iceHits > 0) {
        canvas.drawCircle(
          hole.pos,
          16.5,
          Paint()..color = const Color(0x9981D4FA),
        );
        canvas.drawCircle(
          hole.pos,
          16.5,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0
            ..color = const Color(0xFFE1F5FE),
        );
        if (hole.iceHits == 1) {
          final crack = Paint()
            ..color = Colors.white
            ..strokeWidth = 1.8;
          canvas.drawLine(
            hole.pos + const Offset(-8, -9),
            hole.pos + const Offset(2, 1),
            crack,
          );
          canvas.drawLine(
            hole.pos + const Offset(2, 1),
            hole.pos + const Offset(9, -4),
            crack,
          );
          canvas.drawLine(
            hole.pos + const Offset(2, 1),
            hole.pos + const Offset(-3, 10),
            crack,
          );
        }
      }

      // Bomb screw countdown badge
      if (hole.bombMovesLeft != null) {
        final bColor = const Color(0xFFE53935);
        canvas.drawCircle(
          hole.pos,
          15.5 + pulse * 1.5,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.8
            ..color = bColor,
        );
        canvas.drawCircle(
          hole.pos + const Offset(10, -10),
          9.5,
          Paint()..color = bColor,
        );
        final tp = TextPainter(
          text: TextSpan(
            text: '${hole.bombMovesLeft}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w900,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(
          canvas,
          hole.pos + Offset(10 - tp.width / 2, -10 - tp.height / 2),
        );
      }
    }
  }

  void _drawLiftedScrew(Canvas canvas, Offset holePos, double lift) {
    final eased = Curves.easeOutBack.transform(lift.clamp(0.0, 1.0));
    final headOffset = Offset(10.0 * eased, -18.0 * eased);
    final headPos = holePos + headOffset;

    canvas.drawCircle(
      headPos,
      20.0,
      Paint()
        ..color = Color.fromRGBO(255, 224, 130, 0.35 * eased)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );

    final dx = headPos.dx - holePos.dx;
    final dy = headPos.dy - holePos.dy;
    final shaftLen = math.sqrt(dx * dx + dy * dy);
    if (shaftLen > 2.0) {
      final angle = math.atan2(dy, dx);
      canvas.save();
      canvas.translate(holePos.dx, holePos.dy);
      canvas.rotate(angle);
      final shaftRect = Rect.fromLTWH(0, -6.5, shaftLen, 13.0);
      canvas.drawRRect(
        RRect.fromRectAndRadius(shaftRect, const Radius.circular(4)),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [screwSkin.capLight, screwSkin.capMid, screwSkin.capDark],
          ).createShader(shaftRect),
      );
      final threadPaint = Paint()
        ..color = screwSkin.rim
        ..strokeWidth = 1.3;
      for (double tx = 4; tx < shaftLen - 2; tx += 4.2) {
        canvas.drawLine(Offset(tx, -5.5), Offset(tx + 1.5, 5.5), threadPaint);
      }
      canvas.restore();
    }

    _drawPhillipsScrewHead(canvas, headPos, 15.0, 0.35 * eased);
  }

  void _drawPhillipsScrewHead(
    Canvas canvas,
    Offset center,
    double radius,
    double rotation,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation);

    canvas.drawCircle(
      const Offset(0, 2.2),
      radius,
      Paint()..color = const Color(0x45000000),
    );

    canvas.drawCircle(
      Offset.zero,
      radius,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(-radius * 0.28, -radius * 0.28),
          radius * 1.35,
          [screwSkin.capLight, screwSkin.capMid, screwSkin.capDark],
          const [0.0, 0.55, 1.0],
        ),
    );

    canvas.drawCircle(
      Offset.zero,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..color = screwSkin.rim,
    );

    canvas.drawCircle(
      Offset.zero,
      radius - 2.4,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = const Color(0x66FFFFFF),
    );

    final slotLen = radius * 0.58;
    final slotPaint = Paint()
      ..color = screwSkin.slot
      ..strokeWidth = radius * 0.28
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(-slotLen, 0), Offset(slotLen, 0), slotPaint);
    canvas.drawLine(Offset(0, -slotLen), Offset(0, slotLen), slotPaint);

    final innerSlot = Paint()
      ..color = const Color(0xFF252A2F)
      ..strokeWidth = radius * 0.14
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(-slotLen * 0.85, 0), Offset(slotLen * 0.85, 0), innerSlot);
    canvas.drawLine(Offset(0, -slotLen * 0.85), Offset(0, slotLen * 0.85), innerSlot);

    canvas.restore();
  }

  void _drawActiveTransfer(Canvas canvas) {
    final t = controller.activeTransfer;
    if (t == null) return;
    final p = t.progress.clamp(0.0, 1.0);
    final eased = Curves.easeInOut.transform(p);
    final pos = Offset.lerp(t.from, t.to, eased)!;
    final arcLift = math.sin(p * math.pi) * 28.0;
    final scale = 1.0 + math.sin(p * math.pi) * 0.22;
    _drawPhillipsScrewHead(
      canvas,
      Offset(pos.dx, pos.dy - arcLift),
      13.5 * scale,
      p * math.pi * 2.5,
    );
  }

  void _drawParticles(Canvas canvas) {
    for (final p in controller.particles) {
      canvas.drawCircle(
        p.pos,
        p.size * p.life,
        Paint()..color = p.color.withValues(alpha: p.life.clamp(0.0, 1.0)),
      );
    }
  }

  void _drawFloatingPopups(Canvas canvas) {
    for (final pop in controller.popups) {
      final alpha = pop.life.clamp(0.0, 1.0);
      final tp = TextPainter(
        text: TextSpan(
          text: pop.text,
          style: TextStyle(
            color: pop.color.withValues(alpha: alpha),
            fontSize: 18,
            fontWeight: FontWeight.w900,
            shadows: [
              Shadow(
                color: Colors.black.withValues(alpha: alpha * 0.75),
                offset: const Offset(0, 2),
                blurRadius: 3,
              ),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, pop.pos - Offset(tp.width / 2, tp.height / 2));
    }
  }

  void _drawLevel1Tutorial(Canvas canvas) {
    if (controller.currentLevel.number != 1 ||
        controller.movesCount > 0 ||
        controller.isWon) {
      return;
    }
    final isSelectingScrew = controller.selectedHoleId == null;
    final targetHole = controller.holeById(isSelectingScrew ? 'a1' : 't1');
    if (targetHole == null) return;

    final bob = math.sin(controller.elapsedTime * 6.0) * 6.0;
    final label = isSelectingScrew ? 'Tap screw' : 'Tap empty hole';

    canvas.drawCircle(
      targetHole.pos,
      20 + bob.abs() * 0.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..color = const Color(0xFFFFF176),
    );

    final pillCenter = targetHole.pos + Offset(0, -44 + bob * 0.5);
    final tp = TextPainter(
      text: TextSpan(
        text: label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final pillRect = Rect.fromCenter(
      center: pillCenter,
      width: tp.width + 20,
      height: 26,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(pillRect, const Radius.circular(13)),
      Paint()..color = const Color(0xE64E2A0B),
    );
    tp.paint(
      canvas,
      Offset(pillCenter.dx - tp.width / 2, pillCenter.dy - tp.height / 2),
    );

    final tip = targetHole.pos + Offset(0, -22 + bob * 0.5);
    final arrow = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(tip.dx - 7, tip.dy - 9)
      ..lineTo(tip.dx + 7, tip.dy - 9)
      ..close();
    canvas.drawPath(arrow, Paint()..color = const Color(0xFFFFCA28));
  }

  /// Smart Hint dotted golden arrow from suggested screw to target empty hole.
  void _drawHintArrow(Canvas canvas) {
    if (controller.hintTimer <= 0 ||
        controller.hintHoleId == null ||
        controller.hintTargetHoleId == null) {
      return;
    }
    final src = controller.holeById(controller.hintHoleId!);
    final dst = controller.holeById(controller.hintTargetHoleId!);
    if (src == null || dst == null) return;

    final a = src.pos;
    final b = dst.pos;
    final mid = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2 - 28);
    final dotPaint = Paint()..color = const Color(0xFFFFD54F);

    const steps = 10;
    final shift = (controller.elapsedTime * 2.5) % 1.0;
    for (var i = 0; i < steps; i++) {
      final t = ((i + shift) / steps).clamp(0.0, 1.0);
      final inv = 1.0 - t;
      final p = Offset(
        inv * inv * a.dx + 2 * inv * t * mid.dx + t * t * b.dx,
        inv * inv * a.dy + 2 * inv * t * mid.dy + t * t * b.dy,
      );
      canvas.drawCircle(p, 4.0, dotPaint);
    }

    canvas.drawCircle(
      b,
      20 + math.sin(controller.elapsedTime * 8.0) * 3.0,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..color = const Color(0xFF7CB342),
    );
  }

  _WoodPalette _paletteFor(WoodStyle style) {
    switch (style) {
      case WoodStyle.mahogany:
        return const _WoodPalette(
          light: Color(0xFFB35D2B),
          mid: Color(0xFF91431B),
          dark: Color(0xFF6E3010),
          grain: Color(0x33401805),
          border: Color(0xFF421C07),
        );
      case WoodStyle.oak:
        return const _WoodPalette(
          light: Color(0xFFB98856),
          mid: Color(0xFF996B3D),
          dark: Color(0xFF7B522B),
          grain: Color(0x2F4E3014),
          border: Color(0xFF4A2E14),
        );
      case WoodStyle.honey:
        return const _WoodPalette(
          light: Color(0xFFF6D673),
          mid: Color(0xFFECBF4D),
          dark: Color(0xFFD5A032),
          grain: Color(0x2EA67418),
          border: Color(0xFF6E4B12),
        );
      case WoodStyle.cedar:
        return const _WoodPalette(
          light: Color(0xFFD4894A),
          mid: Color(0xFFBA7035),
          dark: Color(0xFF985623),
          grain: Color(0x2F5E3010),
          border: Color(0xFF4F280D),
        );
    }
  }

  @override
  bool shouldRepaint(covariant BoardPainter oldDelegate) => true;
}

class _WoodPalette {
  final Color light;
  final Color mid;
  final Color dark;
  final Color grain;
  final Color border;

  const _WoodPalette({
    required this.light,
    required this.mid,
    required this.dark,
    required this.grain,
    required this.border,
  });
}
