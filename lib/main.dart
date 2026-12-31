import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/splash_screen.dart';
import 'services/progress_service.dart';
import 'services/sound_service.dart';
import 'widgets/wooden_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  final progress = ProgressService();
  await progress.load();
  final sound = SoundService()
    ..enabled = progress.soundEnabled
    ..musicEnabled = progress.musicEnabled;
  runApp(ScrewPuzzleApp(progress: progress, sound: sound));
}

class ScrewPuzzleApp extends StatelessWidget {
  final ProgressService progress;
  final SoundService sound;

  const ScrewPuzzleApp({
    super.key,
    required this.progress,
    required this.sound,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Screw Puzzle',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: WoodTheme.screenBg,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFD89E4A)),
        useMaterial3: true,
      ),
      home: SplashScreen(progress: progress, sound: sound),
    );
  }
}
