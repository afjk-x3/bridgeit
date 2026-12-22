import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';

import '../support/fake_player.dart';
import '../support/pump_app.dart';

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// The song step's silent song ticks, so its frames are pumped by hand.
Future<void> _openSong(WidgetTester tester) async {
  await openMenu(tester);
  await _tap(tester, find.text('Conjunction Theme Song'));
  await tester.tap(find.text('Play the song'));
  await tester.pump();
  await tester.pump();
}

Future<void> _openMontage(WidgetTester tester) async {
  await openMenu(tester);
  await _tap(tester, find.text('Travelogue'));
  await _tap(tester, find.text('Next'));
  await _tap(tester, find.text('Proceed'));
  await _tap(tester, find.byKey(const ValueKey('pin-saud')));
  await tester.tap(find.textContaining('Drive to'));
  await tester.pump();
  await tester.pump(const Duration(seconds: 2));
  await tester.pump();
}

void main() {
  late FakePlayer music;
  late int players;

  Future<void> pump(
    WidgetTester tester, {
    FakePlayer? player,
    Map<String, Object> prefs = const {},
  }) async {
    music = player ?? FakePlayer();
    players = 0;
    await pumpApp(
      tester,
      silentSong: true,
      prefs: prefs,
      // The first player is the music. The voice, without its clips, stays out
      // of the way.
      newPlayer: () => players++ == 0 ? music : FakePlayer(missing: true),
    );
    await tester.pumpAndSettle();
  }

  const level3 = {
    'unlocked_levels': ['3'],
  };

  // Every state on the way, in the order Android sends them.
  void leave(WidgetTester tester) => const [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ].forEach(tester.binding.handleAppLifecycleStateChanged);

  void comeBack(WidgetTester tester) => const [
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ].forEach(tester.binding.handleAppLifecycleStateChanged);

  testWidgets('one quiet loop plays on across the screens', (tester) async {
    await pump(tester);
    expect(music.asset, 'assets/audio/background.mp3');
    expect(music.loop, LoopMode.all);
    expect(music.playing, isTrue);
    expect(music.volume, closeTo(0.3, 0.001));

    await openMenu(tester);
    await _tap(tester, find.text('Conjunction Theme Song'));
    expect(music.playing, isTrue);
    await _tap(tester, find.byTooltip('Back'));
    await _tap(tester, find.byTooltip('Back'));

    expect(music.starts, 1);

    await tester.pumpWidget(const SizedBox());
    expect(music.disposed, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('it stays paused for the whole song step', (tester) async {
    await pump(tester, prefs: {'level1_plays_v1': 2});
    await _openSong(tester);
    expect(music.playing, isFalse);

    await tester.tap(find.byTooltip('Pause'));
    await tester.pump();
    expect(music.playing, isFalse);

    await tester.tap(find.byTooltip('Play'));
    await tester.pump(const Duration(minutes: 4));
    expect(find.byTooltip('Replay'), findsOneWidget);
    expect(music.playing, isFalse);

    await _tap(tester, find.text('Next'));
    expect(music.playing, isTrue);
    expect(music.starts, 2);
  });

  testWidgets('leaving the song with either Back resumes it', (tester) async {
    await pump(tester);
    await _openSong(tester);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Choose a level'), findsOneWidget);
    expect(music.playing, isTrue);

    await _tap(tester, find.text('Conjunction Theme Song'));
    await tester.tap(find.text('Play the song'));
    await tester.pump();
    expect(music.playing, isFalse);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Choose a level'), findsOneWidget);
    expect(music.playing, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the montage pauses it until Map, Next or Back', (tester) async {
    await pump(tester, prefs: level3);
    await _openMontage(tester);
    expect(music.playing, isFalse);
    await tester.tap(find.text('Map'));
    await tester.pumpAndSettle();
    expect(music.playing, isTrue);

    await _tap(tester, find.byKey(const ValueKey('pin-saud')));
    await tester.tap(find.textContaining('Drive to'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(music.playing, isFalse);
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(seconds: 4));
      await tester.pump(const Duration(milliseconds: 600));
    }
    expect(music.playing, isFalse);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(music.playing, isTrue);
  });

  testWidgets('Back out of the montage resumes it', (tester) async {
    await pump(tester, prefs: level3);
    await _openMontage(tester);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Choose a level'), findsOneWidget);
    expect(music.playing, isTrue);
  });

  testWidgets('the background pauses it, and only a free screen resumes it', (
    tester,
  ) async {
    await pump(tester);
    leave(tester);
    expect(music.playing, isFalse);
    comeBack(tester);
    expect(music.playing, isTrue);

    await _openSong(tester);
    leave(tester);
    comeBack(tester);
    expect(music.playing, isFalse);
  });

  testWidgets('a call ending cannot restart it during the song', (
    tester,
  ) async {
    await pump(tester);
    await _openSong(tester);
    // What just_audio does by itself when an interruption ends.
    unawaited(music.play());
    await tester.pump();
    expect(music.playing, isFalse);
  });

  testWidgets('music that loads late starts only when it is wanted', (
    tester,
  ) async {
    final loading = Completer<void>();
    await pump(tester, player: FakePlayer(loading: loading.future));
    leave(tester);
    loading.complete();
    await tester.pump();
    expect(music.starts, 0);
    comeBack(tester);
    expect(music.playing, isTrue);
  });

  testWidgets('music that loads during the song waits for its end', (
    tester,
  ) async {
    final loading = Completer<void>();
    await pump(tester, player: FakePlayer(loading: loading.future));
    await _openSong(tester);
    loading.complete();
    await tester.pump();
    expect(music.starts, 0);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(music.playing, isTrue);
  });

  testWidgets('a missing track is silent and blocks nothing', (tester) async {
    await pump(tester, player: FakePlayer(missing: true));
    await tester.tap(find.byTooltip('Sound on'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Sound off'), findsOneWidget);
    await _openSong(tester);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    leave(tester);
    comeBack(tester);
    await tester.pumpAndSettle();

    expect(find.text('Choose a level'), findsOneWidget);
    expect(music.starts, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the sound button mutes it from the first three screens', (
    tester,
  ) async {
    await (FontLoader(
      'Nunito',
    )..addFont(rootBundle.load('assets/fonts/Nunito-Variable.ttf'))).load();
    await pump(tester);
    tester.view.physicalSize = const Size(320, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();

    Future<void> muteAndUnmute() async {
      final button = find.byTooltip('Sound on');
      expect(tester.getSize(button), const Size(48, 48));
      expect(
        tester
            .getRect(button)
            .overlaps(tester.getRect(find.bySemanticsLabel('BridgeIt logo'))),
        isFalse,
      );
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(music.volume, 0);
      await tester.tap(find.byTooltip('Sound off'));
      await tester.pumpAndSettle();
      expect(music.volume, closeTo(0.3, 0.001));
    }

    await muteAndUnmute();
    await tester.tap(find.byTooltip('Play'));
    await tester.pumpAndSettle();
    await muteAndUnmute();
    await _tap(tester, find.text('Next'));
    expect(find.text('Choose a level'), findsOneWidget);
    await muteAndUnmute();
    expect(music.starts, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a muted app starts with silent music', (tester) async {
    await pump(tester, prefs: {'sound_on_v1': false});
    expect(music.volume, 0);
  });
}
