import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bridgeit/progress/sound_settings.dart';

void main() {
  test('sound starts on, toggles to off and the choice is remembered', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final sound = SoundSettings(prefs);
    expect(sound.on, isTrue);
    expect(sound.volume, 1.0);

    await sound.toggle();
    expect(sound.on, isFalse);
    expect(sound.volume, 0.0);
    expect(SoundSettings(prefs).on, isFalse);

    await sound.toggle();
    expect(SoundSettings(prefs).on, isTrue);
  });
}
