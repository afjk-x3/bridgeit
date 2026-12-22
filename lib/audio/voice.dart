import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:just_audio/just_audio.dart';
import 'package:provider/provider.dart';

import '../content/models.dart';
import '../progress/sound_settings.dart';
import 'background_music.dart';

/// The recording for one line of docs/VOICE-SCRIPT.md.
String voiceAsset(int clip) =>
    'assets/audio/voice/${clip.toString().padLeft(2, '0')}.mp3';

/// Clips 11 to 17 say "To strengthen the bridge…" for each conjunction.
int strengthenClip(String conjunction) => 11 + fanboys.indexOf(conjunction);

/// The guide's recorded voice: one clip at a time, with the music lowered
/// while it speaks. A missing clip is skipped.
class Voice {
  Voice(this._newPlayer, this._sound, this._music) {
    _sound.addListener(_applyVolume);
    _listener = AppLifecycleListener(
      onPause: () => _setInFront(false),
      onResume: () => _setInFront(true),
    );
  }

  final AudioPlayer Function() _newPlayer;
  final SoundSettings _sound;
  final BackgroundMusic _music;
  late final AppLifecycleListener _listener;
  bool _inFront =
      WidgetsBinding.instance.lifecycleState != AppLifecycleState.paused;
  // The clip being loaded or spoken. Each clip has its own player, so a
  // stopped one can never be heard again.
  AudioPlayer? _player;
  bool _loaded = false;
  // Changes with every say and stop, so an older one knows it is over.
  int _turn = 0;

  /// Speaks [clips] in order, cutting off anything still being said. Returns
  /// the turn to give to [stop].
  int say(List<int> clips) {
    stop(_turn);
    _speak(clips, _turn);
    return _turn;
  }

  /// Ends [turn], unless something newer is already being said.
  void stop(int turn) {
    if (turn != _turn) return;
    _turn++;
    _endClip();
    _music.lowered = false;
  }

  Future<void> _speak(List<int> clips, int turn) async {
    for (final clip in clips) {
      final player = _player = _newPlayer();
      player.playingStream.skipWhile((playing) => !playing).listen((playing) {
        if (player != _player) return;
        // just_audio resumes a player by itself when a phone call ends.
        if (playing && !_inFront) player.pause();
        // A call or unplugged headphones can stop the clip for good.
        if (_inFront) _music.lowered = playing;
      });
      try {
        await player.setAsset(voiceAsset(clip));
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
    _music.lowered = false;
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
    stop(_turn);
    _sound.removeListener(_applyVolume);
    _listener.dispose();
  }
}

/// Speaks [clips] once when [child] appears or the clips change, and stops
/// when it goes. An empty list is a step without a voice.
class VoiceClips extends StatefulWidget {
  const VoiceClips(this.clips, {super.key, required this.child});

  final List<int> clips;
  final Widget child;

  @override
  State<VoiceClips> createState() => _VoiceClipsState();
}

class _VoiceClipsState extends State<VoiceClips> {
  late final Voice _voice;
  late int _turn;

  @override
  void initState() {
    super.initState();
    _voice = context.read<Voice>();
    _turn = _voice.say(widget.clips);
  }

  @override
  void didUpdateWidget(VoiceClips oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(oldWidget.clips, widget.clips)) {
      _turn = _voice.say(widget.clips);
    }
  }

  @override
  void dispose() {
    _voice.stop(_turn);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
