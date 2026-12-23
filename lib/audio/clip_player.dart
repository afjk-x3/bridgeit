import 'package:flutter/widgets.dart';
import 'package:just_audio/just_audio.dart';

import '../progress/sound_settings.dart';

/// Plays short clips one at a time. It follows the sound button, waits while
/// the app is in the background, and skips a missing clip.
class ClipPlayer {
  ClipPlayer(this._newPlayer, this._sound) {
    _sound.addListener(_applyVolume);
    _listener = AppLifecycleListener(
      onPause: () => _setInFront(false),
      onResume: () => _setInFront(true),
    );
  }

  final AudioPlayer Function() _newPlayer;
  final SoundSettings _sound;
  late final AppLifecycleListener _listener;
  bool _inFront =
      WidgetsBinding.instance.lifecycleState != AppLifecycleState.paused;
  // The clip being loaded or played. Each clip has its own player, so a
  // stopped one can never be heard again.
  AudioPlayer? _player;
  bool _loaded = false;
  // Changes with every start and stop, so an older one knows it is over.
  int _turn = 0;

  /// Plays [assets] in order, cutting off anything still playing. Returns the
  /// turn to give to [stop].
  int start(List<String> assets) {
    stop();
    _playAll(assets, _turn);
    return _turn;
  }

  /// Ends [turn], unless something newer is already playing. Without a turn,
  /// ends whatever is playing.
  void stop([int? turn]) {
    if (turn != null && turn != _turn) return;
    _turn++;
    _endClip();
    onPlaying(false);
  }

  /// Called with true when a clip starts, and with false when it is
  /// interrupted or the last one ends.
  @protected
  void onPlaying(bool playing) {}

  Future<void> _playAll(List<String> assets, int turn) async {
    for (final asset in assets) {
      final player = _player = _newPlayer();
      player.playingStream.skipWhile((playing) => !playing).listen((playing) {
        if (player != _player) return;
        // just_audio resumes a player by itself when a phone call ends.
        if (playing && !_inFront) player.pause();
        // A call or unplugged headphones can stop the clip for good.
        if (_inFront) onPlaying(playing);
      });
      try {
        await player.setAsset(asset);
        if (turn != _turn) return;
        _loaded = true;
        _applyVolume();
        _applyPlaying();
        // Not play(), which also completes when the clip is only paused.
        await player.processingStateStream.firstWhere(
          (state) =>
              state == ProcessingState.completed ||
              state == ProcessingState.idle,
        );
      } catch (_) {
        // Missing or unplayable clip: go on to the next one.
      }
      if (turn != _turn) return;
      _endClip();
    }
    onPlaying(false);
  }

  void _endClip() {
    _player?.dispose();
    _player = null;
    _loaded = false;
  }

  void _setInFront(bool inFront) {
    _inFront = inFront;
    _applyPlaying();
  }

  void _applyVolume() => _player?.setVolume(_sound.volume);

  void _applyPlaying() {
    if (!_loaded) return;
    if (_inFront) {
      // Not awaited: play() only completes when playback stops.
      _player?.play().ignore();
    } else {
      _player?.pause();
    }
  }

  void dispose() {
    stop();
    _sound.removeListener(_applyVolume);
    _listener.dispose();
  }
}
