import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Lightweight fluttering confetti celebration overlay.
class ConfettiOverlay extends StatefulWidget {
  final int triggerKey;

  const ConfettiOverlay({super.key, this.triggerKey = 0});

  @override
  State<ConfettiOverlay> createState() => _ConfettiOverlayState();
}

class _ConfettiOverlayState extends State<ConfettiOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late List<_ConfettiBit> _bits;
  final math.Random _rng = math.Random();

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    _bits = _generateBits();
    _ctrl.forward();
  }

  @override
  void didUpdateWidget(covariant ConfettiOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.triggerKey != widget.triggerKey) {
      _bits = _generateBits();
      _ctrl.forward(from: 0);
    }
  }

  List<_ConfettiBit> _generateBits() {
    const colors = [
      Color(0xFFFFCA28),
      Color(0xFFEF5350),
      Color(0xFF66BB6A),
      Color(0xFF42A5F5),
      Color(0xFFAB47BC),
      Color(0xFFFF7043),
    ];
    return List.generate(48, (i) {
      return _ConfettiBit(
        x: _rng.nextDouble(),
        startY: -0.05 - _rng.nextDouble() * 0.25,
        speedY: 0.75 + _rng.nextDouble() * 0.75,
        swayAmp: 0.03 + _rng.nextDouble() * 0.05,
        swayFreq: 3.0 + _rng.nextDouble() * 4.0,
        size: 6.0 + _rng.nextDouble() * 5.0,
        color: colors[i % colors.length],
        rotSpeed: (_rng.nextDouble() - 0.5) * 10.0,
      );
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, __) {
          if (_ctrl.isCompleted) return const SizedBox.shrink();
          return CustomPaint(
            size: Size.infinite,
            painter: _ConfettiPainter(bits: _bits, t: _ctrl.value),
          );
        },
      ),
    );
  }
}

class _ConfettiBit {
  final double x;
  final double startY;
  final double speedY;
  final double swayAmp;
  final double swayFreq;
  final double size;
  final Color color;
  final double rotSpeed;

  const _ConfettiBit({
    required this.x,
    required this.startY,
    required this.speedY,
    required this.swayAmp,
    required this.swayFreq,
    required this.size,
    required this.color,
    required this.rotSpeed,
  });
}

class _ConfettiPainter extends CustomPainter {
  final List<_ConfettiBit> bits;
  final double t;

  const _ConfettiPainter({required this.bits, required this.t});

  @override
  void paint(Canvas canvas, Size size) {
    final fade = (1.0 - (t - 0.7).clamp(0.0, 0.3) / 0.3).clamp(0.0, 1.0);
    for (final b in bits) {
      final y = (b.startY + t * b.speedY * 1.25) * size.height;
      if (y < -20 || y > size.height + 20) continue;
      final x = (b.x + math.sin(t * b.swayFreq + b.x * 10) * b.swayAmp) * size.width;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(t * b.rotSpeed);
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: b.size, height: b.size * 0.55),
        Paint()..color = b.color.withValues(alpha: fade),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) =>
      oldDelegate.t != t;
}
