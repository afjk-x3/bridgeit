import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:provider/provider.dart';

import 'audio/background_music.dart';
import 'audio/bridge_sound.dart';
import 'audio/voice.dart';
import 'content/lexicon.dart';
import 'content/models.dart';
import 'progress/progress_store.dart';
import 'progress/results_store.dart';
import 'progress/sound_settings.dart';
import 'report/answer_sender.dart';
import 'screens/level1_screen.dart';
import 'screens/level2_screen.dart';
import 'screens/level3_screen.dart';
import 'screens/level_menu_screen.dart';
import 'screens/start_screen.dart';
import 'screens/welcome_screen.dart';
import 'theme/app_theme.dart';

class BridgeItApp extends StatelessWidget {
  const BridgeItApp({
    super.key,
    required this.content,
    required this.progress,
    required this.results,
    required this.sound,
    required this.writing,
    this.sender = const AnswerSender(),
    this.newPlayer = AudioPlayer.new,
  });

  final GameContent content;
  final ProgressStore progress;
  final ResultsStore results;
  final SoundSettings sound;
  final WritingTools writing;
  final AnswerSender sender;
  final AudioPlayer Function() newPlayer;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<GameContent>.value(value: content),
        Provider<WritingTools>.value(value: writing),
        Provider<AnswerSender>.value(value: sender),
        ChangeNotifierProvider<ProgressStore>.value(value: progress),
        ChangeNotifierProvider<ResultsStore>.value(value: results),
        ChangeNotifierProvider<SoundSettings>.value(value: sound),
        Provider<BackgroundMusic>(
          lazy: false,
          create: (_) => BackgroundMusic(newPlayer(), sound),
          dispose: (_, music) => music.dispose(),
        ),
        Provider<Voice>(
          create: (context) =>
              Voice(newPlayer, sound, context.read<BackgroundMusic>()),
          dispose: (_, voice) => voice.dispose(),
        ),
        Provider<BridgeSound>(
          create: (_) => BridgeSound(newPlayer, sound),
          dispose: (_, cheer) => cheer.dispose(),
        ),
      ],
      child: MaterialApp(
        title: 'BridgeIt',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        navigatorObservers: [VoiceStopper()],
        routes: {
          '/': (_) => const StartScreen(),
          '/welcome': (_) => const WelcomeScreen(),
          '/levels': (_) => const LevelMenuScreen(),
          '/level/1': (_) => const Level1Screen(),
          '/level/2': (_) => const Level2Screen(),
          '/level/3': (_) => const Level3Screen(),
        },
      ),
    );
  }
}
