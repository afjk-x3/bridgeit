import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'content/content_repository.dart';
import 'content/lexicon.dart';
import 'content/models.dart';
import 'progress/progress_store.dart';
import 'progress/results_store.dart';
import 'progress/sound_settings.dart';
import 'screens/content_error_screen.dart';
import 'theme/app_theme.dart';

/// Test builds never wrote this key, so the first start of 1.0.0 or later
/// clears their progress once. Later updates keep it.
const _releasedKey = 'released_v1';

Future<void> _clearTestProgress(SharedPreferences prefs) async {
  if (prefs.containsKey(_releasedKey)) return;
  await prefs.clear();
  await prefs.setBool(_releasedKey, true);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  try {
    // just_audio never refreshes its copy of a sound, and keeps an empty one
    // for a missing file, so a sound added or replaced later would not play.
    await AudioPlayer.clearAssetCache();
  } catch (_) {
    // Nothing is cached before the first launch.
  }
  try {
    final prefs = await SharedPreferences.getInstance();
    await _clearTestProgress(prefs);
    final content = await loadGameContent(rootBundle);
    runApp(
      BridgeItApp(
        content: content,
        progress: ProgressStore(prefs, content.unlockCodes),
        results: ResultsStore(prefs),
        sound: SoundSettings(prefs),
        writing: await loadWritingTools(rootBundle, content),
      ),
    );
  } catch (error) {
    // A missing asset throws FlutterError, not ContentException.
    runApp(
      MaterialApp(
        theme: buildAppTheme(),
        home: ContentErrorScreen(
          message: error is ContentException
              ? error.message
              : 'Something went wrong while starting the game.\n$error',
        ),
      ),
    );
  }
}
