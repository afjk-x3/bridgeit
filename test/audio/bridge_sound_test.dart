import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bridgeit/widgets/bridge_scene.dart';

import '../support/fake_player.dart';
import '../support/pump_app.dart';

const _order = ['so', 'nor', 'for', 'yet', 'and', 'or', 'but'];
const _asset = 'assets/audio/bridge_crossed.mp3';

void main() {
  // The music, then every clip and cheer, in the order they were asked for.
  late List<FakePlayer> players;

  Iterable<FakePlayer> cheers() => players.where((p) => p.asset == _asset);

  /// Opens Level 2 with bridge [index] ready to cross.
  Future<void> openSturdy(
    WidgetTester tester, {
    int index = 0,
    List<String> written = const ['A', 'B'],
    FakePlayer Function() player = FakePlayer.new,
  }) async {
    players = [];
    await pumpApp(
      tester,
      prefs: {
        'unlocked_levels': ['2'],
        'level2_order_v1': _order,
        'level2_resume_v1': jsonEncode({
          'bridgeIndex': index,
          'written': [for (var i = 0; i < index; i++) <String>[], written],
        }),
      },
      newPlayer: () {
        final made = player();
        players.add(made);
        return made;
      },
    );
    await openMenu(tester);
    await tester.tap(find.text('Building Bridges'));
    await tester.pumpAndSettle();
  }

  /// Sends the car off at its real speed, without reduce motion.
  Future<void> setOff(WidgetTester tester) async {
    final cross = find.text('Cross the Bridge');
    await tester.scrollUntilVisible(
      cross,
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures();
    await tester.pump();
    await tester.tap(cross);
    await tester.pump();
  }

  Future<void> arrive(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 2600));
    await tester.pump();
    await tester.pump();
  }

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

  for (var i = 0; i < _order.length; i++) {
    testWidgets('bridge ${i + 1}: a 2.5 s crossing, then one cheer that '
        'plays on', (tester) async {
      await openSturdy(tester, index: i);
      await setOff(tester);
      await tester.pump(const Duration(milliseconds: 2450));
      expect(find.byType(BridgeScene), findsOneWidget);
      expect(cheers(), isEmpty);

      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump();
      await tester.pump();
      expect(
        i == 6
            ? find.textContaining('Level 2 done!')
            : find.text('LEVEL 2 · BRIDGE ${i + 2} OF 7'),
        findsOneWidget,
      );
      expect(cheers().single.playing, isTrue);
      expect(cheers().single.disposed, isFalse);

      await tester.pump(const Duration(seconds: 3));
      expect(cheers(), hasLength(1));
      cheers().single.finish();
      await tester.pump();
      expect(cheers().single.disposed, isTrue);
      expect(cheers().single.starts, 1);
    });
  }

  testWidgets('leaving during the crossing is silent', (tester) async {
    await openSturdy(tester);
    await setOff(tester);
    // The car would arrive while the level is still sliding away.
    await tester.pump(const Duration(milliseconds: 2400));
    await tester.tap(find.byTooltip('Back'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Choose a level'), findsOneWidget);
    expect(cheers(), isEmpty);
  });

  testWidgets('it leaves the voice and the music level alone', (tester) async {
    await openSturdy(tester);
    await setOff(tester);
    final voice = players.last;
    expect(voice.asset, 'assets/audio/voice/18.mp3');
    await arrive(tester);
    // Bridge 2 has no voice yet, so the music is back at its own level.
    expect(voice.disposed, isTrue);
    expect(cheers().single.playing, isTrue);
    expect(players.first.volume, closeTo(0.3, 0.001));
    expect(players.first.playing, isTrue);
  });

  testWidgets('a missing cheer is silent and the next bridge comes', (
    tester,
  ) async {
    await openSturdy(tester, player: () => FakePlayer(missing: true));
    await setOff(tester);
    await arrive(tester);
    expect(find.text('LEVEL 2 · BRIDGE 2 OF 7'), findsOneWidget);
    expect(cheers().single.starts, 0);
    expect(cheers().single.disposed, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the sound button mutes it, also halfway', (tester) async {
    await openSturdy(tester);
    await setOff(tester);
    await arrive(tester);
    expect(cheers().single.volume, 1);
    await tester.tap(find.byTooltip('Sound on'));
    await tester.pump();
    expect(cheers().single.volume, 0);
  });

  testWidgets('the background pauses it, and it ends on the way back', (
    tester,
  ) async {
    await openSturdy(tester);
    await setOff(tester);
    await arrive(tester);
    leave(tester);
    await tester.pump();
    expect(cheers().single.playing, isFalse);
    comeBack(tester);
    await tester.pump();
    expect(cheers().single.playing, isTrue);
  });

  testWidgets('it never starts in the background', (tester) async {
    final loading = Completer<void>();
    await openSturdy(tester, player: () => FakePlayer(loading: loading.future));
    await setOff(tester);
    await arrive(tester);
    leave(tester);
    loading.complete();
    await tester.pump();
    expect(cheers().single.starts, 0);
  });

  for (final (size, scale) in const [
    (Size(320, 640), 1.3),
    (Size(320, 640), 2.0),
  ]) {
    testWidgets('scrolling away cannot stop the car at $size x$scale', (
      tester,
    ) async {
      await (FontLoader(
        'Nunito',
      )..addFont(rootBundle.load('assets/fonts/Nunito-Variable.ttf'))).load();
      const long =
          'The students from our school walked all the way to the lighthouse '
          'in the afternoon, so they were very tired when they came home.';
      await openSturdy(tester, written: [long, long]);
      tester.view.physicalSize = size;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      await setOff(tester);

      final position = tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position;
      expect(position.maxScrollExtent, greaterThan(0));
      for (final offset in [position.maxScrollExtent, 0.0]) {
        position.jumpTo(offset);
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));
        expect(
          find.byType(BridgeScene, skipOffstage: false),
          findsOneWidget,
          reason: 'at $offset',
        );
      }
      await arrive(tester);
      expect(find.text('LEVEL 2 · BRIDGE 2 OF 7'), findsOneWidget);
      expect(cheers(), hasLength(1));
    });
  }
}
