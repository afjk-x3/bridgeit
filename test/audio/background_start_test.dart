import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bridgeit/audio/background_music.dart';
import 'package:bridgeit/audio/voice.dart';
import 'package:bridgeit/progress/sound_settings.dart';

import '../support/fake_player.dart';

void main() {
  testWidgets('an app that starts in the background waits to be opened', (
    tester,
  ) async {
    const [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);
    SharedPreferences.setMockInitialValues({});
    final sound = SoundSettings(await SharedPreferences.getInstance());
    final musicPlayer = FakePlayer();
    final clip = FakePlayer();
    final music = BackgroundMusic(musicPlayer, sound);
    final voice = Voice(() => clip, sound, music)..say([1]);
    await tester.pump();
    expect(musicPlayer.starts, 0);
    expect(clip.starts, 0);

    const [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);
    await tester.pump();
    expect(musicPlayer.playing, isTrue);
    expect(clip.playing, isTrue);
    voice.dispose();
    music.dispose();
  });
}
