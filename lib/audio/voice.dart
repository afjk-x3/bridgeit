import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../content/models.dart';
import 'background_music.dart';
import 'clip_player.dart';

/// The recording for one line of docs/VOICE-SCRIPT.md.
String voiceAsset(int clip) =>
    'assets/audio/voice/${clip.toString().padLeft(2, '0')}.mp3';

/// Clips 11 to 17 say "To strengthen the bridge…" for each conjunction.
int strengthenClip(String conjunction) => 11 + fanboys.indexOf(conjunction);

/// The guide's recorded voice, with the music lowered while it speaks.
class Voice extends ClipPlayer {
  Voice(super._newPlayer, super._sound, this._music);

  final BackgroundMusic _music;

  /// Speaks [clips] in order. Returns the turn to give to [stop].
  int say(List<int> clips) =>
      start([for (final clip in clips) voiceAsset(clip)]);

  @override
  void onPlaying(bool playing) => _music.lowered = playing;
}

/// Stops the voice as soon as the student leaves a page. [VoiceClips] alone
/// would speak until the page transition ends. A sheet or dialog is not a page.
class VoiceStopper extends NavigatorObserver {
  void _leave(Route<dynamic>? route) {
    if (route is PageRoute) navigator!.context.read<Voice>().stop();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _leave(route);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      _leave(oldRoute);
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
