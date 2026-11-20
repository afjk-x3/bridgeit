import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The sound on/off choice, kept between launches. Muting sets the players'
/// volume to 0 rather than pausing, so the song and its lyrics keep time.
class SoundSettings extends ChangeNotifier {
  SoundSettings(this._prefs) : _on = _prefs.getBool(_key) ?? true;

  static const _key = 'sound_on_v1';

  final SharedPreferences _prefs;
  bool _on;

  bool get on => _on;

  double get volume => _on ? 1.0 : 0.0;

  Future<void> toggle() async {
    _on = !_on;
    notifyListeners();
    await _prefs.setBool(_key, _on);
  }
}
