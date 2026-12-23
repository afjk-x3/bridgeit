import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:bridgeit/audio/voice.dart';
import 'package:bridgeit/content/models.dart';
import 'package:bridgeit/progress/progress_store.dart';

import '../support/fake_player.dart';
import '../support/pump_app.dart';

const _shuffled = ['so', 'nor', 'for', 'yet', 'and', 'or', 'but'];
const _allLevels = {
  'unlocked_levels': ['2', '3'],
};

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text));
  await tester.pumpAndSettle();
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

void main() {
  late FakePlayer music;
  // Every clip's player, in the order they were asked for.
  late List<FakePlayer> voices;
  // The cheer after a bridge is not the voice.
  Iterable<FakePlayer> clips() =>
      voices.where((voice) => voice.asset != 'assets/audio/bridge_crossed.mp3');

  List<int> spoken() => [
    for (final voice in clips())
      int.parse(
        RegExp(r'^assets/audio/voice/(\d\d)\.mp3$')
            .firstMatch(voice.asset!)![1]!,
      ),
  ];

  Iterable<FakePlayer> speaking() =>
      clips().where((voice) => voice.playing && !voice.disposed);

  /// Pumps the app. [voice] makes the player of the nth clip asked for.
  Future<void> pump(
    WidgetTester tester, {
    Map<String, Object> prefs = _allLevels,
    bool newStudent = false,
    FakePlayer Function(int n)? voice,
  }) async {
    music = FakePlayer();
    voices = [];
    var isMusic = true;
    await pumpApp(
      tester,
      silentSong: true,
      newStudent: newStudent,
      prefs: prefs,
      newPlayer: () {
        if (isMusic) {
          isMusic = false;
          return music;
        }
        final player = voice?.call(voices.length) ?? FakePlayer();
        voices.add(player);
        return player;
      },
    );
    await tester.pumpAndSettle();
  }

  /// Lets every clip of the screen play to its end, one at a time.
  Future<void> hearAll(WidgetTester tester) async {
    while (speaking().isNotEmpty) {
      expect(speaking(), hasLength(1));
      speaking().single.finish();
      await tester.pump();
      await tester.pump();
    }
  }

  Future<void> openGreeting(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Play'));
    await tester.pumpAndSettle();
  }

  /// Opens [level] from the menu and forgets the greeting's clips.
  Future<void> openLevel(WidgetTester tester, String level) async {
    await openMenu(tester);
    voices.clear();
    await _tap(tester, level);
  }

  Future<void> writeSentence(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.byType(TextField));
    await tester.enterText(find.byType(TextField), text);
    await tester.pump();
    await _tap(tester, 'Submit');
  }

  Future<void> buildBridge(WidgetTester tester, String conjunction) async {
    await tester.tap(find.byKey(ValueKey('piece-$conjunction')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('gap')));
    await tester.pump();
    await _tap(tester, 'Cross the bridge');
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

  test('the clips are files 01 to 26, with one per conjunction', () {
    expect(voiceAsset(1), 'assets/audio/voice/01.mp3');
    expect(voiceAsset(26), 'assets/audio/voice/26.mp3');
    expect(
      ['for', 'and', 'nor', 'but', 'or', 'yet', 'so'].map(strengthenClip),
      [11, 12, 13, 14, 15, 16, 17],
    );
  });

  testWidgets('greeting: 02 to 05 in order, then the form: 01', (tester) async {
    await pump(tester, newStudent: true);
    expect(voices, isEmpty);
    await openGreeting(tester);
    expect(spoken(), [2]);
    await hearAll(tester);
    expect(spoken(), [2, 3, 4, 5]);

    await _tap(tester, 'Next');
    expect(spoken(), [2, 3, 4, 5, 1]);
  });

  testWidgets('level 1: 06 before the song, 07 before MatchIt', (tester) async {
    await pump(tester, prefs: {'level1_plays_v1': 2});
    await openLevel(tester, 'Conjunction Theme Song');
    expect(spoken(), [6]);

    await tester.tap(find.text('Play the song'));
    await tester.pump();
    expect(speaking(), isEmpty);
    await tester.pump(const Duration(minutes: 4));
    expect(spoken(), [6]);
    await _tap(tester, 'Next');
    expect(spoken(), [6, 7]);

    // Coming back to the MatchIt intro is a new appearance.
    await tester.tap(find.text('No. Let me listen to the song again.'));
    await tester.pump(const Duration(minutes: 4));
    expect(speaking(), isEmpty);
    await _tap(tester, 'Next');
    expect(spoken(), [6, 7, 7]);
    await _tap(tester, 'Yes!');
    expect(speaking(), isEmpty);
  });

  testWidgets('level 2 story: 08 and 09', (tester) async {
    await pump(tester);
    await openLevel(tester, 'Building Bridges');
    await hearAll(tester);
    expect(spoken(), [8, 9]);
    await _tap(tester, 'Next');
    expect(spoken(), [8, 9]);
  });

  for (final (i, conjunction) in _shuffled.indexed) {
    testWidgets('bridge ${i + 1}, "$conjunction": 10, then its own clip', (
      tester,
    ) async {
      await pump(
        tester,
        prefs: {
          ..._allLevels,
          'level2_order_v1': _shuffled,
          'level2_resume_v1': '{"bridgeIndex":$i,"written":[]}',
        },
      );
      await openLevel(tester, 'Building Bridges');
      expect(spoken(), isEmpty);
      await buildBridge(tester, conjunction);
      expect(spoken(), [10]);
      await _tap(tester, 'Strengthen the Bridge');
      expect(spoken(), [10, 11 + fanboys.indexOf(conjunction)]);
      expect(
        find.textContaining("coordinating conjunction, '$conjunction'."),
        findsOneWidget,
      );
      expect(speaking(), hasLength(1));
    });
  }

  testWidgets(
    'typing never repeats a clip, and 18 speaks through the crossing',
    (tester) async {
      await pump(
        tester,
        prefs: {
          ..._allLevels,
          'level2_order_v1': _shuffled,
          'level2_resume_v1': '{"bridgeIndex":1,"written":[]}',
        },
      );
      await openLevel(tester, 'Building Bridges');
      await buildBridge(tester, 'nor');
      await _tap(tester, 'Strengthen the Bridge');
      await writeSentence(tester, 'The dog did not run, nor did the cat sit.');
      expect(spoken(), [10, 13, 18]);

      final sturdy = voices.last;
      await tester.ensureVisible(find.text('Cross the Bridge'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cross the Bridge'));
      await tester.pump();
      expect(spoken(), [10, 13, 18]);
      expect(sturdy.playing, isTrue);
      expect(sturdy.disposed, isFalse);
      await tester.pumpAndSettle();
      expect(find.text('LEVEL 2 · BRIDGE 3 OF 7'), findsOneWidget);
      expect(speaking(), isEmpty);
      expect(spoken(), [10, 13, 18]);
    },
  );

  testWidgets('a step without a bubble is silent', (tester) async {
    await pump(
      tester,
      prefs: {
        ..._allLevels,
        'level2_order_v1': fanboys,
        'level2_resume_v1': '{"bridgeIndex":1,"written":[]}',
      },
    );
    await openLevel(tester, 'Building Bridges');
    await buildBridge(tester, 'and');
    await _tap(tester, 'Strengthen the Bridge');
    await writeSentence(tester, 'The dog ran, and the cat sat.');
    expect(find.text('Quick Facts'), findsOneWidget);
    expect(spoken(), [10, 12]);
    expect(speaking(), isEmpty);
    expect(music.volume, closeTo(0.3, 0.001));
  });

  testWidgets('level 3: 19 to 26, with 23 again after Back', (tester) async {
    await pump(tester);
    await openLevel(tester, 'Travelogue');
    expect(spoken(), [19]);
    await _tap(tester, 'Next');
    expect(spoken(), [19, 20]);
    await _tap(tester, 'Proceed');
    expect(speaking(), isEmpty);

    final pin = find.byKey(const ValueKey('pin-saud'));
    await tester.ensureVisible(pin);
    await tester.tap(pin);
    await tester.pump();
    await tester.tap(find.textContaining('Drive to'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(seconds: 4));
      await tester.pump(const Duration(milliseconds: 600));
    }
    expect(spoken(), [19, 20]);
    voices.clear();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await hearAll(tester);
    expect(spoken(), [21, 22]);
    await _tap(tester, 'Next');
    expect(spoken(), [21, 22, 23]);

    await _tap(tester, 'Next');
    expect(speaking(), isEmpty);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(spoken(), [21, 22, 23, 23]);

    voices.clear();
    await _tap(tester, 'Next');
    final code = tester
        .element(find.byType(TextField))
        .read<GameContent>()
        .level3
        .completionCode;
    await tester.enterText(find.byType(TextField), code);
    await _tap(tester, 'Submit');
    await hearAll(tester);
    expect(spoken(), [24, 25, 26]);
  });

  testWidgets('a missing clip is skipped and the next one plays', (
    tester,
  ) async {
    await pump(tester, voice: (n) => FakePlayer(missing: n == 0 || n == 2));
    await openGreeting(tester);
    expect(spoken(), [2, 3]);
    expect(speaking().single, voices[1]);
    await hearAll(tester);
    expect(spoken(), [2, 3, 4, 5]);
    expect(voices.map((voice) => voice.starts), [0, 1, 0, 1]);
    expect(music.volume, closeTo(0.3, 0.001));
  });

  testWidgets('with every clip missing, it is silent and nothing is blocked', (
    tester,
  ) async {
    await pump(tester, voice: (_) => FakePlayer(missing: true));
    await openLevel(tester, 'Travelogue');
    await _tap(tester, 'Next');
    await _tap(tester, 'Proceed');
    expect(find.text("LET'S EXPLORE TOGETHER!"), findsOneWidget);
    expect(speaking(), isEmpty);
    expect(voices.every((voice) => voice.starts == 0), isTrue);
    expect(music.volume, closeTo(0.3, 0.001));
    expect(tester.takeException(), isNull);
  });

  testWidgets('leaving stops the voice and the clips after it', (tester) async {
    await pump(tester);
    await openGreeting(tester);
    await _tap(tester, 'Next');
    expect(find.text('Choose a level'), findsOneWidget);
    expect(voices.single.disposed, isTrue);
    voices.single.finish();
    await tester.pumpAndSettle();
    expect(spoken(), [2]);
    expect(music.volume, closeTo(0.3, 0.001));
  });

  testWidgets('a clip still loading when the student moves on never plays', (
    tester,
  ) async {
    final loading = Completer<void>();
    await pump(
      tester,
      voice: (n) => FakePlayer(loading: n == 0 ? loading.future : null),
    );
    await openMenu(tester);
    await _tap(tester, 'Travelogue');
    expect(spoken(), [2, 19]);
    loading.complete();
    await tester.pumpAndSettle();
    expect(voices.first.starts, 0);
    expect(voices.first.disposed, isTrue);
    expect(spoken(), [2, 19]);
    expect(speaking().single, voices.last);
  });

  testWidgets('an old screen going does not stop the new voice', (
    tester,
  ) async {
    await pump(tester);
    final voice = tester.element(find.byTooltip('Play')).read<Voice>();
    final old = voice.say([1]);
    await tester.pump();
    final current = voice.say([2]);
    await tester.pump();
    voice.stop(old);
    expect(voices.first.disposed, isTrue);
    expect(speaking().single, voices.last);
    voice.stop(current);
    expect(speaking(), isEmpty);
  });

  testWidgets('rebuilds and the Journey sheet do not repeat a clip', (
    tester,
  ) async {
    await pump(tester);
    await openLevel(tester, 'Travelogue');
    final context = tester.element(find.text('Travelogue'));
    unawaited(context.read<ProgressStore>().markCompleted(1));
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Journey'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(spoken(), [19]);
    expect(speaking(), hasLength(1));

    await hearAll(tester);
    await tester.tap(find.byTooltip('Sound on'));
    await tester.pumpAndSettle();
    expect(spoken(), [19]);
  });

  testWidgets('the music is lower while she speaks', (tester) async {
    await pump(tester);
    await openGreeting(tester);
    expect(music.volume, closeTo(0.1, 0.001));
    voices.last.finish();
    await tester.pump();
    await tester.pump();
    expect(music.volume, closeTo(0.1, 0.001));
    await hearAll(tester);
    expect(music.volume, closeTo(0.3, 0.001));
    expect(music.starts, 1);
  });

  testWidgets('an interrupted clip gives the music its volume back', (
    tester,
  ) async {
    await pump(tester);
    await openGreeting(tester);
    // What just_audio does when a call comes or headphones are unplugged.
    unawaited(music.pause());
    unawaited(voices.last.pause());
    await tester.pump();
    expect(music.volume, closeTo(0.3, 0.001));
    // Changing the volume must not restart the music over the call.
    expect(music.playing, isFalse);

    unawaited(voices.last.play());
    await tester.pump();
    expect(music.volume, closeTo(0.1, 0.001));
  });

  testWidgets('sound off mutes a clip in the middle, and the next one', (
    tester,
  ) async {
    await pump(tester);
    await openGreeting(tester);
    expect(voices.last.volume, 1);
    await tester.tap(find.byTooltip('Sound on'));
    await tester.pumpAndSettle();
    expect(voices.last.volume, 0);
    expect(music.volume, 0);
    voices.last.finish();
    await tester.pumpAndSettle();
    expect(spoken(), [2, 3]);
    expect(voices.last.volume, 0);
    await tester.tap(find.byTooltip('Sound off'));
    await tester.pumpAndSettle();
    expect(voices.last.volume, 1);
    expect(music.volume, closeTo(0.1, 0.001));
  });

  testWidgets('the background pauses a clip, and coming back goes on', (
    tester,
  ) async {
    await pump(tester);
    await openGreeting(tester);
    leave(tester);
    await tester.pump();
    expect(voices.single.playing, isFalse);
    expect(voices.single.disposed, isFalse);

    // A call ending must not make her speak in the background.
    unawaited(voices.single.play());
    await tester.pump();
    expect(voices.single.playing, isFalse);

    comeBack(tester);
    await tester.pump();
    expect(spoken(), [2]);
    expect(voices.single.playing, isTrue);
    expect(music.volume, closeTo(0.1, 0.001));
  });

  testWidgets('a clip that loads in the background waits for the return', (
    tester,
  ) async {
    final loading = Completer<void>();
    await pump(tester, voice: (_) => FakePlayer(loading: loading.future));
    await openGreeting(tester);
    leave(tester);
    loading.complete();
    await tester.pump();
    expect(voices.single.starts, 0);
    comeBack(tester);
    await tester.pump();
    expect(voices.single.playing, isTrue);
  });

  testWidgets('coming back does not revive a voice the student left', (
    tester,
  ) async {
    await pump(tester);
    await openMenu(tester);
    leave(tester);
    comeBack(tester);
    await tester.pumpAndSettle();
    expect(speaking(), isEmpty);
    expect(voices.single.starts, 1);
  });

  testWidgets('leaving a screen stops her at the tap, not after the '
      'transition', (tester) async {
    await pump(tester);
    await openGreeting(tester);
    expect(speaking(), hasLength(1));
    await tester.tap(find.text('Next'));
    await tester.pump();
    expect(speaking(), isEmpty);
    expect(music.volume, closeTo(0.3, 0.001));
    await tester.pumpAndSettle();

    voices.clear();
    await _tap(tester, 'Travelogue');
    expect(spoken(), [19]);
    await tester.tap(find.byTooltip('Back'));
    await tester.pump();
    expect(speaking(), isEmpty);
    expect(music.volume, closeTo(0.3, 0.001));
  });
}
