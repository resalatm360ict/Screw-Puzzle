import 'package:flutter/material.dart';

import '../game/worlds.dart';

/// Illustrated scenic landscape background that changes theme per World.
class ScenicWorldBackground extends StatelessWidget {
  final WorldDef world;
  final Widget child;

  const ScenicWorldBackground({
    super.key,
    required this.world,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _ScenicPainter(world: world),
      child: child,
    );
  }
}

class _ScenicPainter extends CustomPainter {
  final WorldDef world;

  const _ScenicPainter({required this.world});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Sky gradient
    final skyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [world.skyTop, world.skyBottom],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), skyPaint);

    // Soft sun glow
    canvas.drawCircle(
      Offset(w * 0.5, h * 0.14),
      w * 0.28,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.26)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 40),
    );

    // Fluffy clouds
    _drawCloud(canvas, Offset(w * 0.16, h * 0.18), 34);
    _drawCloud(canvas, Offset(w * 0.84, h * 0.15), 40);
    _drawCloud(canvas, Offset(w * 0.28, h * 0.26), 24);
    _drawCloud(canvas, Offset(w * 0.72, h * 0.28), 28);

    // Distant rolling mountains
    final backHill = Path()
      ..moveTo(0, h * 0.62)
      ..quadraticBezierTo(w * 0.22, h * 0.44, w * 0.48, h * 0.56)
      ..quadraticBezierTo(w * 0.78, h * 0.40, w, h * 0.58)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(backHill, Paint()..color = world.hillBack);

    // Mid green hills
    final midHill = Path()
      ..moveTo(0, h * 0.74)
      ..quadraticBezierTo(w * 0.28, h * 0.60, w * 0.56, h * 0.72)
      ..quadraticBezierTo(w * 0.82, h * 0.60, w, h * 0.70)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(midHill, Paint()..color = world.hillMid);

    // Foreground meadow
    final frontHill = Path()
      ..moveTo(0, h * 0.82)
      ..quadraticBezierTo(w * 0.42, h * 0.74, w * 0.74, h * 0.83)
      ..quadraticBezierTo(w * 0.90, h * 0.79, w, h * 0.84)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(frontHill, Paint()..color = world.hillFront);

    // Winding dirt path
    final path = Path()
      ..moveTo(w * 0.36, h)
      ..quadraticBezierTo(w * 0.48, h * 0.90, w * 0.52, h * 0.82)
      ..quadraticBezierTo(w * 0.56, h * 0.76, w * 0.64, h * 0.74)
      ..lineTo(w * 0.68, h * 0.74)
      ..quadraticBezierTo(w * 0.60, h * 0.80, w * 0.58, h * 0.87)
      ..quadraticBezierTo(w * 0.54, h * 0.95, w * 0.62, h)
      ..close();
    canvas.drawPath(path, Paint()..color = world.pathColor);

    // Stylized pine trees on left/right edges
    _drawPine(canvas, Offset(w * 0.08, h * 0.77), 38, world.hillFront);
    _drawPine(canvas, Offset(w * 0.92, h * 0.78), 44, world.hillFront);
    _drawPine(canvas, Offset(w * 0.14, h * 0.85), 28, world.hillMid);

    // Tiny wildflowers
    final flowerColors = [
      const Color(0xFFFFF59D),
      const Color(0xFFFFAB91),
      const Color(0xFFCE93D8),
      Colors.white,
    ];
    final spots = [
      Offset(w * 0.12, h * 0.91),
      Offset(w * 0.22, h * 0.94),
      Offset(w * 0.82, h * 0.90),
      Offset(w * 0.88, h * 0.95),
      Offset(w * 0.74, h * 0.93),
    ];
    for (var i = 0; i < spots.length; i++) {
      canvas.drawCircle(
        spots[i],
        3.2,
        Paint()..color = flowerColors[i % flowerColors.length],
      );
    }
  }

  void _drawCloud(Canvas canvas, Offset center, double r) {
    final p = Paint()..color = Colors.white.withValues(alpha: 0.78);
    canvas.drawCircle(center, r * 0.65, p);
    canvas.drawCircle(center + Offset(-r * 0.55, r * 0.15), r * 0.48, p);
    canvas.drawCircle(center + Offset(r * 0.55, r * 0.18), r * 0.52, p);
  }

  void _drawPine(Canvas canvas, Offset base, double height, Color color) {
    final darker = Color.lerp(color, Colors.black, 0.22)!;
    final p = Path()
      ..moveTo(base.dx, base.dy - height)
      ..lineTo(base.dx - height * 0.34, base.dy)
      ..lineTo(base.dx + height * 0.34, base.dy)
      ..close();
    canvas.drawPath(p, Paint()..color = darker);
  }

  @override
  bool shouldRepaint(covariant _ScenicPainter oldDelegate) =>
      oldDelegate.world.number != world.number;
}
