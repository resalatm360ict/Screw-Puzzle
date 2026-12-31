import 'dart:async';

import 'package:flutter/material.dart';

import '../services/progress_service.dart';
import '../services/sound_service.dart';
import '../widgets/wooden_ui.dart';
import 'home_screen.dart';

/// Branded wooden splash screen using the custom Screw Puzzle logo.
class SplashScreen extends StatefulWidget {
  final ProgressService progress;
  final SoundService sound;

  const SplashScreen({
    super.key,
    required this.progress,
    required this.sound,
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();

    Timer(const Duration(milliseconds: 1400), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 450),
          pageBuilder: (_, __, ___) => HomeScreen(
            progress: widget.progress,
            sound: widget.sound,
          ),
          transitionsBuilder: (_, anim, __, child) =>
              FadeTransition(opacity: anim, child: child),
        ),
      );
    });
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFF6D99A),
              Color(0xFFE7B668),
              Color(0xFFC98C47),
            ],
          ),
        ),
        child: Center(
          child: ScaleTransition(
            scale: CurvedAnimation(parent: _anim, curve: Curves.easeOutBack),
            child: FadeTransition(
              opacity: _anim,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 140,
                    height: 140,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: const Color(0xFF5A3410),
                        width: 4,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x553A1E05),
                          offset: Offset(0, 8),
                          blurRadius: 18,
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Image.asset(
                      'assets/icon/app_icon.png',
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(height: 22),
                  const WoodenBadge(text: 'SCREW PUZZLE', fontSize: 24),
                  const SizedBox(height: 8),
                  const Text(
                    'Wood Nuts & Bolts',
                    style: TextStyle(
                      color: Color(0xFF4E2A0B),
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 28),
                  const SizedBox(
                    width: 140,
                    child: LinearProgressIndicator(
                      minHeight: 7,
                      backgroundColor: Color(0x555A3410),
                      color: Color(0xFFFFF8E1),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
