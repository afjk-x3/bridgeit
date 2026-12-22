import 'package:flutter/widgets.dart';
import 'package:just_audio/just_audio.dart';
import 'package:provider/provider.dart';

import '../progress/sound_settings.dart';

const _asset = 'assets/audio/background.mp3';
const _musicVolume = 0.3;
const _loweredVolume = 0.1;

/// The quiet loop behind every screen. It plays whenever the app is in front
/// and nothing holds it; a missing track leaves the app silent.
class BackgroundMusic {
  BackgroundMusic(this._player, this._sound) {
    _sound.addListener(_apply);
    _listener = AppLifecycleListener(
      onPause: () => _setInFront(false),
      onResume: () => _setInFront(true),
    );
    // just_audio resumes a player by itself when a phone call ends.
    _player.playingStream.listen((playing) {
      if (playing && !_wanted) _player.pause();
    });
    _load();
  }

  final AudioPlayer _player;
  final SoundSettings _sound;
  late final AppLifecycleListener _listener;
  bool _loaded = false;
  // The app may already be in the background when it finishes starting.
  bool _inFront =
      WidgetsBinding.instance.lifecycleState != AppLifecycleState.paused;
  int _holds = 0;
  bool _lowered = false;

  bool get _wanted => _inFront && _holds == 0;

  Future<void> _load() async {
    try {
      await _player.setAsset(_asset);
      await _player.setLoopMode(LoopMode.all);
      _loaded = true;
      _apply();
    } catch (_) {
      // Missing or unplayable track: the app runs without music.
    }
  }

  void _setInFront(bool inFront) {
    _inFront = inFront;
    _apply();
  }

  /// Pauses the music until a matching [release].
  void hold() {
    _holds++;
    _apply();
  }

  void release() {
    _holds--;
    _apply();
  }

  /// Makes room for the guide's voice. Only the volume changes: playing here
  /// would restart music that a phone call has paused.
  set lowered(bool lowered) {
    _lowered = lowered;
    _applyVolume();
  }

  void _applyVolume() => _player.setVolume(
    _sound.volume * (_lowered ? _loweredVolume : _musicVolume),
  );

  void _apply() {
    if (!_loaded) return;
    _applyVolume();
    if (_wanted) {
      // Not awaited: play() only completes when playback stops.
      _player.play().ignore();
    } else {
      _player.pause();
    }
  }

  void dispose() {
    _sound.removeListener(_apply);
    _listener.dispose();
    _player.dispose();
  }
}

/// Holds the background music for as long as [child] is on screen.
class MusicHold extends StatefulWidget {
  const MusicHold({super.key, required this.child});

  final Widget child;

  @override
  State<MusicHold> createState() => _MusicHoldState();
}

class _MusicHoldState extends State<MusicHold> {
  late final BackgroundMusic _music;

  @override
  void initState() {
    super.initState();
    _music = context.read<BackgroundMusic>()..hold();
  }

  @override
  void dispose() {
    _music.release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
