import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';

/// Records what a player was told to do, without a native audio engine.
class FakePlayer extends Fake implements AudioPlayer {
  FakePlayer({this.missing = false, this.loading});

  /// Loading fails, as for a file that isn't in the app.
  final bool missing;

  /// Loading waits for this.
  final Future<void>? loading;

  final _playing = StreamController<bool>.broadcast();
  final _state = StreamController<ProcessingState>.broadcast();
  String? asset;
  LoopMode? loop;
  bool disposed = false;

  /// How many times playback started.
  int starts = 0;

  @override
  bool playing = false;

  @override
  double volume = 1;

  @override
  Stream<bool> get playingStream => _playing.stream;

  @override
  Stream<ProcessingState> get processingStateStream => _state.stream;

  /// Plays to the end. Like just_audio, [playing] stays true.
  void finish() => _state.add(ProcessingState.completed);

  @override
  Future<Duration?> setAsset(
    String assetPath, {
    String? package,
    bool preload = true,
    Duration? initialPosition,
    dynamic tag,
  }) async {
    asset = assetPath;
    await loading;
    if (missing) throw PlayerException(0, 'missing', null);
    return const Duration(minutes: 2);
  }

  @override
  Future<void> setLoopMode(LoopMode mode) async => loop = mode;

  @override
  Future<void> setVolume(double volume) async => this.volume = volume;

  // Like just_audio, completes only when playback stops.
  @override
  Future<void> play() async {
    if (playing) return;
    playing = true;
    starts++;
    _playing.add(true);
    await _playing.stream.firstWhere((playing) => !playing);
  }

  @override
  Future<void> pause() async {
    if (!playing) return;
    playing = false;
    _playing.add(false);
  }

  @override
  Future<void> dispose() async => disposed = true;
}
