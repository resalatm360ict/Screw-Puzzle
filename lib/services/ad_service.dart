import 'dart:async';

import 'package:flutter/material.dart';

import '../widgets/wooden_ui.dart';

/// Rewarded ad hook ready for `google_mobile_ads` drop-in when publishing.
///
/// Currently presents a polished 2-second wooden reward-bonus preview dialog
/// so `2x Coins` and `Free +30s` flows work end-to-end without API keys.
class AdService {
  static Future<bool> showRewardedAd(
    BuildContext context, {
    required String rewardLabel,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _RewardPreviewDialog(rewardLabel: rewardLabel),
    );
    return result ?? false;
  }
}

class _RewardPreviewDialog extends StatefulWidget {
  final String rewardLabel;

  const _RewardPreviewDialog({required this.rewardLabel});

  @override
  State<_RewardPreviewDialog> createState() => _RewardPreviewDialogState();
}

class _RewardPreviewDialogState extends State<_RewardPreviewDialog> {
  double _progress = 0.0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    const step = Duration(milliseconds: 50);
    _timer = Timer.periodic(step, (t) {
      if (!mounted) return;
      setState(() {
        _progress += 0.025;
        if (_progress >= 1.0) {
          _progress = 1.0;
          t.cancel();
          Navigator.of(context).pop(true);
        }
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 290),
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF7E4),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: WoodTheme.border, width: 3.0),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const WoodenBadge(text: 'REWARD BONUS', fontSize: 17),
            const SizedBox(height: 14),
            const Icon(
              Icons.play_circle_fill_rounded,
              size: 48,
              color: Color(0xFF7CB342),
            ),
            const SizedBox(height: 10),
            Text(
              'Unlocking ${widget.rewardLabel}...',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: WoodTheme.textDark,
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: _progress,
                minHeight: 10,
                backgroundColor: const Color(0xFFCBB68E),
                color: const Color(0xFF7CB342),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
