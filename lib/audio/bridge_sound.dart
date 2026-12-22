import 'clip_player.dart';

/// The cheer when the car reaches the far side of a Level 2 bridge. It belongs
/// to the app, not the bridge, so the next bridge does not cut it off.
class BridgeSound extends ClipPlayer {
  BridgeSound(super._newPlayer, super._sound);

  void play() => start(const ['assets/audio/bridge_crossed.mp3']);
}
