import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:bridgeit/content/models.dart';
import 'package:bridgeit/progress/results_store.dart';
import 'package:bridgeit/screens/level1_screen.dart';
import 'package:bridgeit/widgets/song_player.dart';

import '../support/pump_app.dart';

const _done = 'Level 1 done! Ask your teacher for the code.';
const _listen = 'No. Let me listen to the song again.';

Finder _slot(String conjunction) => find.byKey(ValueKey('slot-$conjunction'));
Finder _function(String function) => find.byKey(ValueKey('fn-$function'));

Level1Content _content(WidgetTester tester) =>
    tester.element(find.byType(Level1Screen)).read<GameContent>().level1;

Future<void> _tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text));
  await tester.pumpAndSettle();
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

Future<void> _openLevel(
  WidgetTester tester, {
  Map<String, Object> prefs = const {},
}) async {
  await pumpApp(tester, silentSong: true, prefs: prefs);
  await openMenu(tester);
  await tester.tap(find.text('Conjunction Theme Song'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Play the song'));
  await tester.pumpAndSettle();
}

/// Plays the silent song through once.
Future<void> _playOnce(WidgetTester tester) async {
  final content = _content(tester);
  // The first play starts by itself.
  if (find.byTooltip('Pause').evaluate().isEmpty) {
    await tester.tap(find.byTooltip('Replay'));
  }
  await tester.pump();
  await tester.pump(Duration(milliseconds: content.lyrics.last.startMs + 7000));
}

Future<void> _reachMatchIt(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await _playOnce(tester);
  }
  await _tapText(tester, 'Next');
  await _tapText(tester, 'Yes!');
}

Future<void> _tapPlace(
  WidgetTester tester,
  String conjunction,
  String function,
) async {
  await tester.ensureVisible(_function(function));
  await tester.pumpAndSettle();
  await tester.tap(_function(function));
  await tester.pump();
  await tester.ensureVisible(_slot(conjunction));
  await tester.pumpAndSettle();
  await tester.tap(_slot(conjunction));
  await tester.pumpAndSettle();
}

Future<void> _placeAllRight(WidgetTester tester) async {
  for (final pair in _content(tester).matchIt) {
    await _tapPlace(tester, pair.conjunction, pair.function);
  }
}

void main() {
  testWidgets('Next waits for three full plays and the counter moves', (
    tester,
  ) async {
    await _openLevel(tester);

    bool nextEnabled() => tester
        .widget<FilledButton>(find.widgetWithText(FilledButton, 'Next'))
        .enabled;
    expect(find.text('0/3'), findsOneWidget);
    expect(nextEnabled(), isFalse);

    expect(find.byTooltip('Pause'), findsOneWidget);
    await _playOnce(tester);
    expect(find.text('1/3'), findsOneWidget);
    expect(nextEnabled(), isFalse);
    expect(find.byKey(const ValueKey('song-ended')), findsOneWidget);
    expect(
      find.text(
        'The song has ended. Tap replay to hear it again: 2 more to go.',
      ),
      findsOneWidget,
    );

    await _playOnce(tester);
    await _playOnce(tester);
    expect(find.text('3/3'), findsOneWidget);
    expect(nextEnabled(), isTrue);
  });

  testWidgets('the lyric card follows the song', (tester) async {
    await _openLevel(tester);
    final lyrics = _content(tester).lyrics;
    Text now() => tester.widget<Text>(find.byKey(const ValueKey('lyric-now')));
    if (lyrics.first.startMs > 0) {
      expect(find.byKey(const ValueKey('lyric-now')), findsNothing);
    } else {
      expect(now().data, lyrics.first.text);
    }

    await tester.tap(find.byTooltip('Sound on'));
    await tester.pump(Duration(milliseconds: lyrics[2].startMs + 100));
    expect(find.byTooltip('Sound off'), findsOneWidget);
    expect(find.text('0/3'), findsOneWidget);

    expect(now().data, lyrics[2].text);
    expect(find.text(lyrics[3].text), findsOneWidget);
  });

  testWidgets('each lyric wraps on a small phone at large text size', (
    tester,
  ) async {
    final font = rootBundle.load('assets/fonts/Nunito-Variable.ttf');
    await (FontLoader('Nunito')..addFont(font)).load();
    await _openLevel(tester);
    await tester.tap(find.byTooltip('Pause'));
    tester.view.physicalSize = const Size(360, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final song = tester.widget<SongPlayer>(find.byType(SongPlayer));
    for (final line in _content(tester).lyrics) {
      song.onPosition!(Duration(milliseconds: line.startMs));
      await tester.pump();
      final active = find.byKey(const ValueKey('lyric-now'));
      final rendered = tester.renderObject<RenderParagraph>(active);
      expect(tester.widget<Text>(active).data, line.text);
      expect(rendered.didExceedMaxLines, isFalse);
      await tester.ensureVisible(active);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('plays are kept after leaving the level', (tester) async {
    await _openLevel(tester);
    await _playOnce(tester);
    expect(find.text('1/3'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Conjunction Theme Song'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Play the song'));
    await tester.pumpAndSettle();
    expect(find.text('1/3'), findsOneWidget);

    // With all three plays heard, the level opens at the MatchIt question.
    await _playOnce(tester);
    await _playOnce(tester);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Conjunction Theme Song'));
    await tester.pumpAndSettle();
    expect(find.text('Play the song'), findsNothing);
    expect(find.text('Yes!'), findsOneWidget);

    // Listening again shows the player with the car at the last stop.
    await _tapText(tester, _listen);
    expect(find.byType(SongPlayer), findsOneWidget);
    expect(find.text('3/3'), findsOneWidget);
    await _tapText(tester, 'Next');
    expect(find.text('Yes!'), findsOneWidget);
  });

  testWidgets('the intro car waits at the stop already reached', (
    tester,
  ) async {
    await pumpApp(tester, silentSong: true, prefs: {'level1_plays_v1': 2});
    await openMenu(tester);
    await tester.tap(find.text('Conjunction Theme Song'));
    await tester.pumpAndSettle();
    final car = tester.widget<AnimatedAlign>(find.byType(AnimatedAlign));
    expect((car.alignment as Alignment).x, closeTo(2 / 3 * 2 - 1, 0.001));
  });

  testWidgets('MatchIt can go back to the song without replaying 3 times', (
    tester,
  ) async {
    await _openLevel(tester);
    for (var i = 0; i < 3; i++) {
      await _playOnce(tester);
    }
    await _tapText(tester, 'Next');

    await _tapText(tester, _listen);
    expect(find.text(_content(tester).lyrics.first.text), findsOneWidget);
    expect(find.text('SING ALONG!'), findsNothing);
    expect(
      find.descendant(of: find.byType(Card), matching: find.byType(SongPlayer)),
      findsOneWidget,
    );

    await _tapText(tester, 'Next');
    expect(find.text('Yes!'), findsOneWidget);
  });

  testWidgets('a finished level needs no plays on a replay', (tester) async {
    await _openLevel(
      tester,
      prefs: {
        'completed_levels': ['1'],
      },
    );

    expect(find.byKey(const ValueKey('play-counter')), findsNothing);
    await _tapText(tester, 'Next');
    expect(find.text('Yes!'), findsOneWidget);
  });

  testWidgets('tray lists every function and Submit needs all seven', (
    tester,
  ) async {
    await _openLevel(tester);
    await _reachMatchIt(tester);

    bool submitEnabled() => tester
        .widget<FilledButton>(find.widgetWithText(FilledButton, 'Submit'))
        .enabled;
    final pairs = _content(tester).matchIt;
    for (final pair in pairs) {
      expect(find.text(pair.conjunction), findsOneWidget);
      expect(_function(pair.function), findsOneWidget);
    }
    expect(submitEnabled(), isFalse);

    await _placeAllRight(tester);
    expect(submitEnabled(), isTrue);
  });

  testWidgets('dragging a function fills its slot', (tester) async {
    await _openLevel(tester);
    await _reachMatchIt(tester);
    final pair = _content(tester).matchIt.first;
    await tester.ensureVisible(_function(pair.function));
    await tester.pumpAndSettle();

    await tester.timedDrag(
      _function(pair.function),
      tester.getCenter(_slot(pair.conjunction)) -
          tester.getCenter(_function(pair.function)),
      const Duration(milliseconds: 300),
    );
    await tester.pumpAndSettle();

    expect(_function(pair.function), findsNothing);
    expect(
      find.descendant(
        of: _slot(pair.conjunction),
        matching: find.text(pair.function),
      ),
      findsOneWidget,
    );
  });

  testWidgets('tapping a filled slot sends the function back', (tester) async {
    await _openLevel(tester);
    await _reachMatchIt(tester);
    final pair = _content(tester).matchIt.first;
    await _tapPlace(tester, pair.conjunction, pair.function);

    await tester.tap(_slot(pair.conjunction));
    await tester.pumpAndSettle();

    expect(_function(pair.function), findsOneWidget);
  });

  testWidgets('Submit keeps right pairs and returns wrong ones', (
    tester,
  ) async {
    await _openLevel(tester);
    await _reachMatchIt(tester);
    final pairs = _content(tester).matchIt;
    final (a, b) = (pairs[0], pairs[1]);
    await _tapPlace(tester, a.conjunction, b.function);
    await _tapPlace(tester, b.conjunction, a.function);
    for (final pair in pairs.skip(2)) {
      await _tapPlace(tester, pair.conjunction, pair.function);
    }

    await _tapText(tester, 'Submit');

    expect(
      find.text('2 pairs went back to the bottom. Try them again.'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel(RegExp('wrong, try again')), findsNWidgets(2));
    expect(_function(a.function), findsOneWidget);
    expect(_function(b.function), findsOneWidget);
    expect(find.byIcon(Icons.check), findsNWidgets(5));
    expect(find.text(_done), findsNothing);

    await _tapPlace(tester, a.conjunction, a.function);
    await _tapPlace(tester, b.conjunction, b.function);
    await _tapText(tester, 'Submit');
    expect(find.text(_done), findsOneWidget);
  });

  testWidgets('finishing asks for the code and goes straight to level 2', (
    tester,
  ) async {
    await _openLevel(tester);
    await _reachMatchIt(tester);
    await _placeAllRight(tester);
    await _tapText(tester, 'Submit');

    await tester.enterText(find.byType(TextField), 'BRIDGE2');
    await tester.tap(find.text('Unlock'));
    await tester.pumpAndSettle();
    expect(find.text('Level 1 done!'), findsOneWidget);
    expect(find.text(_done), findsNothing);
    await tester.tap(find.text('Play level 2'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Oh no! The bridge is broken'), findsOneWidget);
    expect(find.text('Level 2 unlocked!'), findsNothing);
  });

  testWidgets('finishing records the result and offers no send button', (
    tester,
  ) async {
    await _openLevel(tester);
    await _reachMatchIt(tester);
    await _placeAllRight(tester);
    await _tapText(tester, 'Submit');

    expect(find.text(_done), findsOneWidget);
    expect(find.text('Send my answers'), findsNothing);
    final result =
        tester
                .element(find.byType(Level1Screen))
                .read<ResultsStore>()
                .results['1']
            as Map<String, dynamic>;
    expect(result['plays'], 3);
    expect(result['attempts'], [<String>[]]);
    expect(result['activeMs'], isA<int>());
  });

  testWidgets('the header reads MatchIt on the MatchIt steps', (tester) async {
    await _openLevel(tester);
    await _reachMatchIt(tester);
    expect(
      find.descendant(of: find.byType(AppBar), matching: find.text('MatchIt')),
      findsOneWidget,
    );
  });

  testWidgets('the board keeps its height as the tray empties', (tester) async {
    // Real glyph widths: the test font's squares make the tray far taller.
    final nunito = rootBundle.load('assets/fonts/Nunito-Variable.ttf');
    await (FontLoader('Nunito')..addFont(nunito)).load();
    await _openLevel(tester);
    await _reachMatchIt(tester);
    final board = find.byKey(const ValueKey('match-board'));
    final before = tester.getSize(board).height;

    final pairs = _content(tester).matchIt;
    for (final pair in pairs.take(4)) {
      await _tapPlace(tester, pair.conjunction, pair.function);
    }

    expect(tester.getSize(board).height, before);
  });

  testWidgets('the MatchIt instructions follow Wireframes v3', (tester) async {
    await _openLevel(tester);
    for (var i = 0; i < 3; i++) {
      await _playOnce(tester);
    }
    await _tapText(tester, 'Next');

    expect(
      find.text(
        'Drag the right function to its coordinating conjunction, or tap '
        'the function and then its slot.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('match-example')), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        "Example: the function 'to add' moves into the slot next to 'and'",
      ),
      findsOneWidget,
    );
  });

  testWidgets('every MatchIt slot is visible without scrolling', (
    tester,
  ) async {
    // The test font draws every glyph as a square, which makes the function
    // chips far taller than on a phone, so measure with the real font.
    final nunito = rootBundle.load('assets/fonts/Nunito-Variable.ttf');
    await (FontLoader('Nunito')..addFont(nunito)).load();
    await _openLevel(tester);
    // A 20:9 phone below its status and navigation bars.
    tester.view.physicalSize = const Size(411, 840);
    await _reachMatchIt(tester);
    for (final pair in _content(tester).matchIt) {
      expect(_slot(pair.conjunction).hitTestable(), findsOneWidget);
    }
  });

  testWidgets('MatchIt fits a 360x640 phone', (tester) async {
    await _openLevel(tester);
    tester.view.physicalSize = const Size(360, 640);
    await tester.pump();
    await _reachMatchIt(tester);

    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Submit'));
    await tester.pumpAndSettle();
    expect(find.text('Submit').hitTestable(), findsOneWidget);
  });
}
