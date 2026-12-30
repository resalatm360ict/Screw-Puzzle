import 'package:flutter/material.dart';

/// Shared wooden color palette for HUD buttons, badges, timer bar, and dialogs.
class WoodTheme {
  static const Color woodLight = Color(0xFFEFC67A);
  static const Color woodMid = Color(0xFFDCAC5E);
  static const Color woodDark = Color(0xFFC08A3C);
  static const Color border = Color(0xFF6D431D);
  static const Color textDark = Color(0xFF4E2A0B);
  static const Color timerTrack = Color(0xFF6A2E25);
  static const Color screenBg = Color(0xFFFAF7F1);
}

class WoodenIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  final String? tooltip;
  final String? badge;

  const WoodenIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.size = 46,
    this.tooltip,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final button = Opacity(
      opacity: enabled ? 1.0 : 0.45,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [WoodTheme.woodLight, WoodTheme.woodMid, WoodTheme.woodDark],
              ),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: WoodTheme.border, width: 2.2),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x333D220A),
                  offset: Offset(0, 3),
                  blurRadius: 4,
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(icon, color: WoodTheme.textDark, size: size * 0.56),
                if (badge != null)
                  Positioned(
                    right: 3,
                    top: 2,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(
                        color: WoodTheme.textDark,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        badge!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );

    if (tooltip != null) {
      return Tooltip(message: tooltip!, child: button);
    }
    return button;
  }
}

class WoodenBadge extends StatelessWidget {
  final String text;
  final double fontSize;

  const WoodenBadge({
    super.key,
    required this.text,
    this.fontSize = 22,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 9),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [WoodTheme.woodLight, WoodTheme.woodMid, WoodTheme.woodDark],
        ),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: WoodTheme.border, width: 2.4),
        boxShadow: const [
          BoxShadow(
            color: Color(0x333D220A),
            offset: Offset(0, 3),
            blurRadius: 4,
          ),
        ],
      ),
      child: Text(
        text,
        style: TextStyle(
          color: WoodTheme.textDark,
          fontSize: fontSize,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}

class WoodenTimerBar extends StatelessWidget {
  final double remainingSeconds;
  final int totalSeconds;
  final double freezeSeconds;

  const WoodenTimerBar({
    super.key,
    required this.remainingSeconds,
    required this.totalSeconds,
    this.freezeSeconds = 0.0,
  });

  String _formatTime(double seconds) {
    final s = seconds.ceil().clamp(0, 3599);
    final mins = (s ~/ 60).toString().padLeft(2, '0');
    final secs = (s % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  Color _barColor(double ratio) {
    if (freezeSeconds > 0) return const Color(0xFF29B6F6);
    if (ratio > 0.45) return const Color(0xFF7CB342);
    if (ratio > 0.20) return const Color(0xFFFBC02D);
    return const Color(0xFFE53935);
  }

  @override
  Widget build(BuildContext context) {
    final ratio = (remainingSeconds / totalSeconds).clamp(0.0, 1.0);
    final isFrozen = freezeSeconds > 0;
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isFrozen
              ? const [Color(0xFFB3E5FC), Color(0xFF81D4FA)]
              : const [WoodTheme.woodLight, WoodTheme.woodMid],
        ),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isFrozen ? const Color(0xFF0277BD) : WoodTheme.border,
          width: 2.2,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x283D220A),
            offset: Offset(0, 2),
            blurRadius: 3,
          ),
        ],
      ),
      child: Row(
        children: [
          if (isFrozen) ...[
            const Icon(Icons.ac_unit_rounded, size: 15, color: Color(0xFF01579B)),
            const SizedBox(width: 3),
          ],
          SizedBox(
            width: isFrozen ? 48 : 52,
            child: Text(
              isFrozen
                  ? '${freezeSeconds.ceil()}s'
                  : _formatTime(remainingSeconds),
              style: TextStyle(
                color: isFrozen ? const Color(0xFF01579B) : WoodTheme.textDark,
                fontSize: 15,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Container(
              height: 18,
              decoration: BoxDecoration(
                color: WoodTheme.timerTrack,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: WoodTheme.border, width: 1.4),
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: ratio,
                  child: Container(
                    decoration: BoxDecoration(
                      color: _barColor(ratio),
                      borderRadius: BorderRadius.circular(2.5),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          _barColor(ratio).withValues(alpha: 1.0),
                          Color.lerp(_barColor(ratio), Colors.black, 0.18)!,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class WoodenButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback onPressed;
  final bool secondary;

  const WoodenButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.secondary = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = secondary
        ? const [Color(0xFFF6E7CA), Color(0xFFE7CE9E)]
        : const [WoodTheme.woodLight, WoodTheme.woodMid, WoodTheme.woodDark];
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: colors,
            ),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: WoodTheme.border, width: 2.4),
            boxShadow: const [
              BoxShadow(
                color: Color(0x333D220A),
                offset: Offset(0, 3),
                blurRadius: 4,
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, color: WoodTheme.textDark, size: 22),
                const SizedBox(width: 8),
              ],
              Text(
                label,
                style: const TextStyle(
                  color: WoodTheme.textDark,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
