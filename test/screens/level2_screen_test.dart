import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:bridgeit/content/models.dart';
import 'package:bridgeit/game/sentence_checker.dart';
import 'package:bridgeit/progress/progress_store.dart';
import 'package:bridgeit/progress/results_store.dart';
import 'package:bridgeit/screens/level2_screen.dart';
import 'package:bridgeit/report/answer_report.dart';
import 'package:bridgeit/report/answer_sender.dart';
import 'package:bridgeit/widgets/bridge_scene.dart';
import 'package:bridgeit/widgets/conjunction_piece.dart';
import 'package:bridgeit/widgets/writing_panel.dart';

import '../support/pump_app.dart';

const _broke = "The bridge collapsed! Let's try this bridge again.";
const _done = 'Level 2 done! Ask your teacher for the code.';
const _sturdy = 'Now the bridge seems sturdy. I can finally cross!';
const _factsTask = 'Task: Use one of these words to write another sentence.';
const _joiningNote =
    'No comma before it in the middle of a sentence. If it starts the '
    'sentence, put a comma after its clause.';
const _animals = ['dog', 'cat', 'bird', 'horse', 'pig', 'duck', 'goat'];

final _gap = find.byKey(const ValueKey('gap'));
Finder _piece(String word) => find.byKey(ValueKey('piece-$word'));

Future<void> _open(
  WidgetTester tester, {
  Map<String, Object> prefs = const {},
  AnswerSender sender = const AnswerSender(),
}) async {
  // The shaking bridge loops forever, so pumpAndSettle would never settle.
  // Its movement is tested on its own in bridge_scene_test.dart.
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  await pumpApp(
    tester,
    sender: sender,
    prefs: {
      'unlocked_levels': ['2'],
      if (!prefs.containsKey('level2_resume_v1')) 'level2_order_v1': fanboys,
      ...prefs,
    },
  );
  await openMenu(tester);
  await tester.tap(find.text('Building Bridges'));
  await tester.pumpAndSettle();
}

Future<void> _openBridge(WidgetTester tester) async {
  await _open(tester);
  await tester.tap(find.text('Next'));
  await tester.pumpAndSettle();
}

GameContent _game(WidgetTester tester) =>
    tester.element(find.byType(Level2Screen)).read<GameContent>();

Bridge _first(WidgetTester tester) => _game(tester).level2.bridges.first;

Future<void> _tap(WidgetTester tester, String text) async {
  final target = find.text(text);
  if (target.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      target,
      150,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

Future<void> _tryPiece(WidgetTester tester, String word) async {
  await tester.tap(_piece(word));
  await tester.pump();
  await tester.tap(_gap);
  await tester.pump();
  await _tap(tester, 'Cross the bridge');
}

Future<void> _write(WidgetTester tester, String text) async {
  final field = find.byType(TextField);
  if (field.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      field,
      160,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await tester.ensureVisible(field);
  await tester.enterText(field, text);
  await tester.pump();
  await _tap(tester, 'Submit');
}

String _sentence(int i, String word) {
  final (a, b) = (_animals[i], _animals[(i + 1) % 7]);
  return word == 'nor'
      ? 'The $a did not run, nor did the $b sit.'
      : 'The $a ran far, $word the $b sat down.';
}

String _similar(int i, QuickFact fact) {
  final (a, b) = (_animals[i], _animals[(i + 1) % 7]);
  return fact.rule == QuickFactRule.linking
      ? 'The $a ran far; ${fact.word}, the $b sat down.'
      : 'The $a ran far ${fact.word} the $b sat down.';
}

/// Plays one bridge from the tray to the far cliff.
Future<void> _playBridge(WidgetTester tester, int i, {String? id}) async {
  final game = _game(tester);
  final bridge = id == null
      ? game.level2.bridges[i]
      : game.level2.bridges.singleWhere((b) => b.conjunction == id);
  await _tryPiece(tester, bridge.conjunction);
  await _tap(tester, 'Strengthen the Bridge');
  await _write(tester, _sentence(i, bridge.conjunction));
  final facts = game.quickFacts[bridge.conjunction];
  if (facts != null) {
    await _write(tester, _similar(i, facts.last));
  }
  await _tap(tester, 'Cross the Bridge');
}

bool _enabled(WidgetTester tester, String word) =>
    tester.widget<ConjunctionPiece>(_piece(word)).enabled;

Finder _inCaption(String sentence) => find.descendant(
  of: find.byKey(const ValueKey('pier-caption')),
  matching: find.textContaining(sentence, findRichText: true),
);

Finder _pierKey(int n) => find.byKey(ValueKey('pier-$n'));

double _amplitude(WidgetTester tester) =>
    tester.widget<BridgeWobble>(find.byKey(const ValueKey('wobble'))).amplitude;

Finder _inBar(String text) =>
    find.descendant(of: find.byType(AppBar), matching: find.text(text));

bool _crossEnabled(WidgetTester tester) => tester
    .widget<FilledButton>(find.widgetWithText(FilledButton, 'Cross the bridge'))
    .enabled;

/// Crosses the last bridge, which is already sturdy, to finish the level.
Future<void> _finishLevel(WidgetTester tester, AnswerSender sender) async {
  await _open(
    tester,
    sender: sender,
    prefs: {
      'level2_resume_v1':
          '{"bridgeIndex":6,"written":[[],[],[],[],[],[],["A","B"]]}',
    },
  );
  await _tap(tester, 'Cross the Bridge');
  expect(find.text(_done), findsOneWidget);
}

void main() {
  testWidgets('starts with the story, then the first bridge', (tester) async {
    await _open(tester);
    expect(find.textContaining('Oh no! The bridge is broken'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    final first = _first(tester);
    expect(_inBar('LEVEL 2 · BRIDGE 1 OF 7'), findsOneWidget);
    expect(find.text('Building Bridges'), findsOneWidget);
    expect(find.byTooltip('Journey'), findsOneWidget);
    expect(
      find.bySemanticsLabel('${first.left}, _____ ${first.right}'),
      findsOneWidget,
    );
    for (final clause in [first.left, first.right]) {
      expect(
        find.descendant(
          of: find.byType(BridgeScene),
          matching: find.text(clause),
        ),
        findsOneWidget,
      );
    }
    expect(_crossEnabled(tester), isFalse);
    for (final word in fanboys) {
      expect(_enabled(tester, word), isTrue, reason: word);
    }
  });

  testWidgets('dragging a piece fills the gap until Cross is pressed', (
    tester,
  ) async {
    await _openBridge(tester);
    final word = _first(tester).conjunction;

    await tester.timedDrag(
      _piece(word),
      tester.getCenter(_gap) - tester.getCenter(_piece(word)),
      const Duration(milliseconds: 300),
    );
    await tester.pumpAndSettle();

    expect(
      find.descendant(of: _gap, matching: find.text(', $word')),
      findsOneWidget,
    );
    expect(_crossEnabled(tester), isTrue);
    expect(find.text('Strengthen the Bridge'), findsNothing);
  });

  testWidgets('the tries counter counts down in plain English', (tester) async {
    await _openBridge(tester);
    final bridge = _first(tester);
    final wrong = fanboys
        .where((w) => w != bridge.conjunction)
        .take(2)
        .toList();

    await _tryPiece(tester, wrong[0]);
    expect(find.text('2 tries left'), findsOneWidget);
    await _tryPiece(tester, wrong[1]);
    expect(find.text('1 try left'), findsOneWidget);
  });

  testWidgets('a wrong piece stays in the gap with its hint', (tester) async {
    await _openBridge(tester);
    final bridge = _first(tester);
    final wrong = bridge.hints.keys.first;

    await _tryPiece(tester, wrong);

    expect(
      find.descendant(of: _gap, matching: find.text(', $wrong')),
      findsOneWidget,
    );
    expect(find.text(bridge.hints[wrong]!), findsOneWidget);
    expect(_enabled(tester, wrong), isFalse);
    expect(_enabled(tester, bridge.conjunction), isTrue);
    expect(find.bySemanticsLabel('Bridge cracked'), findsOneWidget);
    expect(_crossEnabled(tester), isFalse);
  });

  testWidgets('another piece replaces the wrong one', (tester) async {
    await _openBridge(tester);
    final bridge = _first(tester);
    await _tryPiece(tester, bridge.hints.keys.first);

    await tester.tap(_piece(bridge.conjunction));
    await tester.pump();
    await tester.tap(_gap);
    await tester.pump();

    expect(
      find.descendant(of: _gap, matching: find.text(', ${bridge.conjunction}')),
      findsOneWidget,
    );
    expect(_crossEnabled(tester), isTrue);
  });

  testWidgets('the checklist follows the sentence as it is typed', (
    tester,
  ) async {
    await _openBridge(tester);
    await _tryPiece(tester, 'for');
    await _tap(tester, 'Strengthen the Bridge');
    bool met(String label) => find
        .byWidgetPredicate(
          (w) => w is Semantics && w.properties.label == '$label: done',
        )
        .evaluate()
        .isNotEmpty;

    expect(find.text("Comma right before 'for'"), findsOneWidget);
    expect(met("Uses 'for'"), isFalse);

    await tester.enterText(find.byType(TextField), 'I ran, for');
    await tester.pump();

    expect(met('Starts with a capital'), isTrue);
    expect(met("Uses 'for'"), isTrue);
    expect(met("Comma right before 'for'"), isTrue);
    expect(met('Ends with . ! or ?'), isFalse);
  });

  testWidgets('a wrong sentence shows the hint once', (tester) async {
    await _openBridge(tester);
    final bridge = _first(tester);
    await _tryPiece(tester, 'for');
    await _tap(tester, 'Strengthen the Bridge');
    expect(find.textContaining('Another example:'), findsNothing);

    await _write(tester, 'bad');

    for (final example in bridge.examples) {
      expect(find.textContaining('Another example: $example'), findsOneWidget);
    }
    await tester.enterText(find.byType(TextField), 'bad, more');
    await tester.pump();
    expect(find.textContaining('Another example:'), findsOneWidget);
  });

  testWidgets('three wrong tries collapse the bridge, and it restarts', (
    tester,
  ) async {
    await _openBridge(tester);
    final bridge = _first(tester);
    final wrong = fanboys.where((w) => w != bridge.conjunction).take(3);

    final crackedAfter = [
      ['Left support cracked'],
      ['Left support cracked', 'Right support cracked'],
      <String>[],
    ];
    for (final (i, word) in wrong.indexed) {
      await _tryPiece(tester, word);
      for (final label in crackedAfter[i]) {
        expect(find.bySemanticsLabel(label), findsOneWidget, reason: '$i');
      }
    }

    expect(find.text(_broke), findsOneWidget);
    expect(find.bySemanticsLabel('Bridge broken'), findsOneWidget);
    expect(find.text('Cross the bridge'), findsNothing);

    await _tap(tester, 'Try again');

    expect(_inBar('LEVEL 2 · BRIDGE 1 OF 7'), findsOneWidget);
    for (final word in fanboys) {
      expect(_enabled(tester, word), isTrue, reason: word);
    }
  });

  testWidgets('the bar shows its whole text beside both buttons', (
    tester,
  ) async {
    final font = rootBundle.load('assets/fonts/Nunito-Variable.ttf');
    await (FontLoader('Nunito')..addFont(font)).load();
    await _openBridge(tester);
    await _tryPiece(tester, _first(tester).conjunction);
    await _tap(tester, 'Strengthen the Bridge');
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    for (final (width, scale) in [(320.0, 1.0), (320.0, 1.3), (360.0, 1.0)]) {
      tester.view.physicalSize = Size(width, 640);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final sound = tester.getRect(find.byTooltip('Sound on'));
      for (final text in ['LEVEL 2 · BRIDGE 1 OF 7', 'Strengthen the bridge']) {
        final line = _inBar(text);
        expect(tester.getRect(line).right, lessThanOrEqualTo(sound.left));
        expect(tester.getRect(line).top, greaterThanOrEqualTo(0));
        expect(tester.getRect(line).bottom, lessThanOrEqualTo(72));
        // No word is broken: every line starts at a word.
        final paragraph = tester.renderObject<RenderParagraph>(line);
        for (final word in RegExp(r'\S+').allMatches(text)) {
          expect(
            paragraph.getBoxesForSelection(
              TextSelection(baseOffset: word.start, extentOffset: word.end),
            ),
            hasLength(1),
            reason: '${word[0]} at $width x$scale',
          );
        }
      }
    }
  });

  testWidgets('the right piece explains why, then asks for a sentence', (
    tester,
  ) async {
    await _openBridge(tester);
    final bridge = _first(tester);

    await _tryPiece(tester, bridge.conjunction);

    expect(find.text('That is correct! ${bridge.explanation}'), findsOneWidget);
    await _tap(tester, 'Strengthen the Bridge');
    expect(_inBar('Strengthen the bridge'), findsOneWidget);
    expect(
      find.textContaining("coordinating conjunction, 'for'."),
      findsOneWidget,
    );
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('a failed sentence says what to fix and adds no foundation', (
    tester,
  ) async {
    await _openBridge(tester);
    await _tryPiece(tester, 'for');
    await _tap(tester, 'Strengthen the Bridge');

    await _write(tester, 'the dog ran far, for it was late.');

    expect(
      find.text('Start your sentence with a capital letter.'),
      findsOneWidget,
    );
    expect(find.text('the dog ran far, for it was late.'), findsOneWidget);
    expect(find.text('Quick Facts'), findsNothing);
  });

  testWidgets('a copied example is rejected', (tester) async {
    await _openBridge(tester);
    final bridge = _first(tester);
    await _tryPiece(tester, 'for');
    await _tap(tester, 'Strengthen the Bridge');

    for (final sample in [
      '${bridge.left}, ${bridge.conjunction} ${bridge.right}',
      ...bridge.examples,
    ]) {
      await _write(tester, sample);
      expect(find.textContaining("Don't copy"), findsOneWidget);
    }
  });

  testWidgets('sentences become foundations and Quick Facts follow '
      'the first', (tester) async {
    await _openBridge(tester);
    final facts = _game(tester).quickFacts['for']!;
    await _tryPiece(tester, 'for');
    await _tap(tester, 'Strengthen the Bridge');
    final first = _sentence(0, 'for');

    await _write(tester, first);

    expect(_inCaption(first), findsOneWidget);
    for (final fact in facts) {
      expect(find.textContaining(fact.word, findRichText: true), findsWidgets);
    }

    await _write(tester, 'The dog ran far, for the cat sat down.');
    expect(find.textContaining('Quick Facts in your'), findsOneWidget);

    await _write(tester, 'The dog ran far because the cat sat down.');
    expect(
      _inCaption('The dog ran far because the cat sat down.'),
      findsOneWidget,
    );
    expect(find.text(_sturdy), findsOneWidget);
  });

  testWidgets('tapping a filled gap empties it', (tester) async {
    await _openBridge(tester);
    await tester.tap(_piece('for'));
    await tester.pump();
    await tester.tap(_gap);
    await tester.pump();
    expect(_crossEnabled(tester), isTrue);

    await tester.tap(_gap);
    await tester.pump();

    expect(_crossEnabled(tester), isFalse);
    expect(find.descendant(of: _gap, matching: find.text('?')), findsOneWidget);
  });

  testWidgets('the Quick Facts words stay on the writing screen', (
    tester,
  ) async {
    await _open(
      tester,
      prefs: {
        'level2_resume_v1':
            '{"bridgeIndex":1,"written":[["A"],["The dog ran, and I sat."]]}',
      },
    );

    for (final fact in _game(tester).quickFacts['and']!) {
      expect(find.text('; ${fact.word},'), findsOneWidget);
    }
    expect(find.text(_joiningNote), findsNothing);
  });

  testWidgets('Quick Facts show each word with its punctuation', (
    tester,
  ) async {
    await _open(
      tester,
      prefs: {
        'level2_resume_v1': '{"bridgeIndex":3,"written":[[],[],[],["The dog ran, but I sat."]]}',
      },
    );

    expect(find.text('although'), findsOneWidget);
    expect(find.text('; however,'), findsOneWidget);
    // Above the linking words, so "it" can only mean the joining word.
    expect(
      tester.getBottomLeft(find.text(_joiningNote)).dy,
      lessThan(tester.getTopLeft(find.text('; however,')).dy),
    );
  });

  testWidgets('a similar word follows its own punctuation', (tester) async {
    await _open(
      tester,
      prefs: {
        'level2_resume_v1':
            '{"bridgeIndex":1,"written":[["A"],["The dog ran, and I sat."]]}',
      },
    );

    await _write(tester, 'The dog ran, moreover the cat sat.');

    expect(
      find.text("Put a semicolon before 'moreover' and a comma after it."),
      findsOneWidget,
    );
  });

  for (final index in [0, 1, 3, 5, 6]) {
    testWidgets(
      'Quick Facts bridge ${index + 1} keeps references and input accessible',
      (tester) async {
        const accepted =
            'The students stayed inside the classroom after lunch while the rain fell outside.';
        await _open(
          tester,
          prefs: {
            'level2_resume_v1': jsonEncode({
              'bridgeIndex': index,
              'written': [
                for (var i = 0; i < index; i++) [],
                [accepted],
              ],
            }),
          },
        );
        tester.view.physicalSize = const Size(320, 640);
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpAndSettle();
        final game = _game(tester);
        final bridge = game.level2.bridges[index];
        final original =
            '${bridge.left}, ${bridge.conjunction} ${bridge.right}';
        for (final fact in game.quickFacts[bridge.conjunction]!) {
          final linking = fact.rule == QuickFactRule.linking;
          expect(
            find.text(linking ? '; ${fact.word},' : fact.word),
            findsOneWidget,
          );
        }
        await tester.scrollUntilVisible(
          find.text(original),
          120,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text(original), findsOneWidget);
        expect(_inCaption(accepted), findsOneWidget);
        tester.view.viewInsets = const FakeViewPadding(bottom: 235);
        await tester.pumpAndSettle();
        await _write(tester, 'A sentence without a Quick Facts word.');
        final feedback = find.textContaining(
          'Use one of the words from Quick Facts',
        );
        await tester.ensureVisible(feedback);
        await tester.pumpAndSettle();
        expect(feedback.hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('nor has one sentence only', (tester) async {
    await _open(
      tester,
      prefs: {'level2_resume_v1': '{"bridgeIndex":2,"written":[[],[],[]]}'},
    );
    await _tryPiece(tester, 'nor');
    await _tap(tester, 'Strengthen the Bridge');

    await _write(tester, _sentence(2, 'nor'));

    expect(find.text(_sturdy), findsOneWidget);
    expect(find.text('Quick Facts'), findsNothing);
  });

  testWidgets('all 7 bridges take 12 sentences and finish the level', (
    tester,
  ) async {
    final order = fanboys.reversed.toList();
    await _open(tester, prefs: {'level2_order_v1': order});
    await _tap(tester, 'Next');
    final progress = tester
        .element(find.byType(Level2Screen))
        .read<ProgressStore>();

    for (var i = 0; i < 7; i++) {
      expect(_inBar('LEVEL 2 · BRIDGE ${i + 1} OF 7'), findsOneWidget);
      if (i == 0) await _tryPiece(tester, 'for');
      await _playBridge(tester, i, id: order[i]);
    }

    expect(find.text(_done), findsOneWidget);
    expect(progress.isCompleted(2), isTrue);

    final results = tester
        .element(find.byType(Level2Screen))
        .read<ResultsStore>();
    expect(results.level2Resume, isNull);
    final bridges = (results.results['2'] as Map)['bridges'] as List;
    expect(bridges, hasLength(7));
    final sentences = bridges.expand((b) => (b as Map)['sentences'] as List);
    expect(sentences, hasLength(12));
    expect(bridges.map((b) => b['conjunction']), order);
    final lines = reportLines(
      null,
      results.results,
      DateTime(2026),
    ).map((line) => line.$2).toList();
    for (final (i, id) in order.indexed) {
      final start = lines.indexOf("Bridge '$id'");
      expect(start, greaterThanOrEqualTo(0));
      expect(lines[start + 1], startsWith('Wrong tries: ${i == 0 ? 1 : 0},'));
      expect(lines[start + 2], '"${_sentence(i, id)}"');
    }
    final pdf = await tester.runAsync(
      () => buildAnswerReport(null, results.results, DateTime(2026)),
    );
    expect(ascii.decode(pdf!.sublist(0, 5)), '%PDF-');
    expect((sentences.first as Map)['attempts'], 1);
  });

  testWidgets('Send my answers shares the recorded result', (tester) async {
    final sender = FakeSender();
    await _finishLevel(tester, sender);

    await _tap(tester, 'Send my answers');

    expect((sender.sent!['2'] as Map)['bridges'], isA<List>());
  });

  testWidgets('a failed send says so', (tester) async {
    await _finishLevel(tester, FakeSender(fails: true));

    await _tap(tester, 'Send my answers');

    expect(find.text("Couldn't send your answers. Try again."), findsOneWidget);
  });

  testWidgets('wrong tries, collapses and attempts are recorded and kept', (
    tester,
  ) async {
    await _openBridge(tester);
    for (final word in ['and', 'nor', 'but']) {
      await _tryPiece(tester, word);
    }
    await _tap(tester, 'Try again');
    await _tryPiece(tester, 'so');
    await _tryPiece(tester, 'for');
    await _tap(tester, 'Strengthen the Bridge');
    await _write(tester, 'the dog ran far, for it was late.');
    await _write(tester, 'The dogg ran far, for it was late.');

    // Leave and come back: the numbers must survive a resume.
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Building Bridges'));
    await tester.pumpAndSettle();
    await _write(tester, 'The dog ran far because the cat sat down.');

    final results = tester
        .element(find.byType(Level2Screen))
        .read<ResultsStore>();
    final stats = results.level2Resume!.stats.first;
    expect(stats['wrongTries'], 4);
    expect(stats['collapses'], 1);
    final sentences = stats['sentences'] as List;
    expect(sentences.first, {
      'text': 'The dogg ran far, for it was late.',
      'attempts': 2,
      'spellingWarnings': 1,
      'unsure': false,
    });
    expect(sentences, hasLength(2));
  });

  testWidgets('a student continues at the bridge where they stopped', (
    tester,
  ) async {
    await _openBridge(tester);
    await _playBridge(tester, 0);
    expect(_inBar('LEVEL 2 · BRIDGE 2 OF 7'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Building Bridges'));
    await tester.pumpAndSettle();

    expect(_inBar('LEVEL 2 · BRIDGE 2 OF 7'), findsOneWidget);
  });

  testWidgets('shuffled writing resumes with its foundations and report row', (
    tester,
  ) async {
    final order = ['and', 'nor', 'yet', 'for', 'so', 'but', 'or'];
    await _open(tester, prefs: {'level2_order_v1': order});
    await _tap(tester, 'Next');
    await _playBridge(tester, 0, id: 'and');
    await _tryPiece(tester, 'so');
    await _tryPiece(tester, 'nor');
    await _tap(tester, 'Strengthen the Bridge');
    final sentence = _sentence(1, 'nor');
    await _write(tester, sentence);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await _tap(tester, 'Building Bridges');
    expect(_inBar('LEVEL 2 · BRIDGE 2 OF 7'), findsOneWidget);
    expect(_inCaption(sentence), findsOneWidget);
    expect(find.text(_sturdy), findsOneWidget);
    final resume = tester
        .element(find.byType(Level2Screen))
        .read<ResultsStore>()
        .level2Resume!;
    expect(resume.bridgeId, 'nor');
    final row = resume.stats.singleWhere((r) => r['conjunction'] == 'nor');
    expect(row['wrongTries'], 1);
    expect(row['sentences'].single['text'], sentence);
  });
  testWidgets('a student continues after an accepted sentence', (tester) async {
    await _open(
      tester,
      prefs: {
        'level2_resume_v1':
            '{"bridgeIndex":0,"written":[["The dog ran, for I came."]]}',
      },
    );

    expect(_inCaption('The dog ran, for I came.'), findsOneWidget);
    expect(find.text('Quick Facts'), findsOneWidget);
  });

  testWidgets('a bad resume value starts fresh', (tester) async {
    await _open(tester, prefs: {'level2_resume_v1': '{nope'});

    expect(find.textContaining('Oh no! The bridge is broken'), findsOneWidget);
  });

  for (var i = 0; i < 7; i++) {
    testWidgets('bridge ${i + 1} wraps fully on a small phone at 200%', (
      tester,
    ) async {
      final font = rootBundle.load('assets/fonts/Nunito-Variable.ttf');
      await (FontLoader('Nunito')..addFont(font)).load();
      await _open(
        tester,
        prefs: {'level2_resume_v1': '{"bridgeIndex":$i,"written":[]}'},
      );
      tester.view.physicalSize = const Size(320, 640);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      final bridge = _game(tester).level2.bridges[i];

      Future<void> read(String text) async {
        final label = find.text(text);
        if (label.evaluate().isEmpty) {
          await tester.scrollUntilVisible(
            label,
            160,
            scrollable: find.byType(Scrollable).first,
          );
        }
        await tester.ensureVisible(label);
        await tester.pumpAndSettle();
        final paragraph = tester.renderObject<RenderParagraph>(label);
        expect(paragraph.didExceedMaxLines, isFalse);
        expect(tester.getRect(label).width, lessThanOrEqualTo(320));
        // Scrolling brings the last line into view even for a tall caption.
        await Scrollable.ensureVisible(tester.element(label), alignment: 1);
        await tester.pumpAndSettle();
        final end = paragraph
            .getBoxesForSelection(
              TextSelection(
                baseOffset: text.length - 1,
                extentOffset: text.length,
              ),
            )
            .last;
        final point = paragraph.localToGlobal(end.toRect().center);
        expect(tester.getRect(label).contains(point), isTrue);
        expect(
          tester.getRect(find.byType(Scrollable).first).contains(point),
          isTrue,
        );
      }

      expect(find.byTooltip('Sound on').hitTestable(), findsOneWidget);
      for (final clause in [bridge.left, bridge.right]) {
        final label = find.text(clause);
        final paragraph = tester.renderObject<RenderParagraph>(label);
        expect(paragraph.didExceedMaxLines, isFalse);
        final lastGlyph = paragraph
            .getBoxesForSelection(
              TextSelection(
                baseOffset: clause.length - 1,
                extentOffset: clause.length,
              ),
            )
            .last
            .toRect();
        expect(
          (Offset.zero & paragraph.size).contains(lastGlyph.center),
          isTrue,
        );
        expect(tester.getRect(label).overlaps(tester.getRect(_gap)), isFalse);
      }
      await read('${bridge.left}, _____ ${bridge.right}');
      final wrong = bridge.hints.keys.first;
      Future<void> choose(String word) async {
        await tester.tap(_piece(word));
        await tester.pump();
        await tester.ensureVisible(_gap);
        await tester.pumpAndSettle();
        await tester.tap(_gap);
        await tester.pump();
        final tile = find.descendant(of: _gap, matching: find.text(', $word'));
        final glyphs = tester.renderObject<RenderParagraph>(tile);
        final last = glyphs
            .getBoxesForSelection(
              TextSelection(
                baseOffset: word.length + 1,
                extentOffset: word.length + 2,
              ),
            )
            .last;
        expect(
          tester
              .getRect(_gap)
              .contains(glyphs.localToGlobal(last.toRect().center)),
          isTrue,
        );
        await _tap(tester, 'Cross the bridge');
      }

      await choose(wrong);
      await read(bridge.hints[wrong]!);
      await choose(bridge.conjunction);
      await read('That is correct! ${bridge.explanation}');
      await _tap(tester, 'Strengthen the Bridge');
      await _tap(tester, 'Submit');
      final exampleHint = tester
          .widget<Text>(find.textContaining(bridge.examples.last))
          .data!;
      expect(exampleHint, contains(bridge.examples.first));
      await read(exampleHint);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('every step fits a 360x640 phone', (tester) async {
    await _open(tester);
    tester.view.physicalSize = const Size(360, 640);
    await tester.pump();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    await _tryPiece(tester, 'for');
    expect(tester.takeException(), isNull);
    await _tap(tester, 'Strengthen the Bridge');
    await tester.scrollUntilVisible(
      find.text('Submit'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await _write(tester, _sentence(0, 'for'));
    // The list builds lazily, so scroll the way a student would.
    await tester.scrollUntilVisible(
      find.text('Submit'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Submit'));
    await tester.pumpAndSettle();
    expect(find.text('Submit').hitTestable(), findsOneWidget);

    // Two piers and a two-sentence caption still fit.
    await _write(tester, 'The dog ran far because the cat sat down.');
    expect(tester.takeException(), isNull);
    final cross = find.text('Cross the Bridge');
    await tester.scrollUntilVisible(
      cross,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(cross.hitTestable(), findsOneWidget);
  });

  testWidgets('an accepted sentence becomes pier 1', (tester) async {
    await _openBridge(tester);
    await _tryPiece(tester, 'for');
    await _tap(tester, 'Strengthen the Bridge');
    await _write(tester, _sentence(0, 'for'));

    expect(find.text('1 · for'), findsOneWidget);
  });

  testWidgets('resume with one sentence shows pier 1 and half shake', (
    tester,
  ) async {
    await _open(
      tester,
      prefs: {
        'level2_resume_v1': '{"bridgeIndex":0,"written":[["I stayed inside, for it was raining."]]}',
      },
    );

    expect(_pierKey(1), findsOneWidget);
    expect(_pierKey(2), findsNothing);
    expect(_amplitude(tester), 0.5);
  });

  testWidgets('the second pier names the Quick Facts word', (tester) async {
    await _openBridge(tester);
    await _tryPiece(tester, 'for');
    await _tap(tester, 'Strengthen the Bridge');
    await _write(tester, _sentence(0, 'for'));
    await _write(tester, 'The dog ran far because the cat sat down.');

    expect(find.text('2 · because'), findsOneWidget);
    expect(_amplitude(tester), 0);
  });

  testWidgets('nor bridge: one pier, then still', (tester) async {
    await _open(
      tester,
      prefs: {'level2_resume_v1': '{"bridgeIndex":2,"written":[[],[],[]]}'},
    );
    await _tryPiece(tester, 'nor');
    await _tap(tester, 'Strengthen the Bridge');
    await _write(tester, _sentence(2, 'nor'));

    expect(_pierKey(1), findsOneWidget);
    expect(_pierKey(2), findsNothing);
    expect(_amplitude(tester), 0);
  });

  testWidgets('the story fits a 360x640 phone with large text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _open(tester);
    tester.view.physicalSize = const Size(360, 640);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final last = find.textContaining('from each side of the bridge');
    await tester.scrollUntilVisible(last, 100);
    expect(last.hitTestable(), findsOneWidget);
    expect(find.text('Next').hitTestable(), findsOneWidget);
  });

  testWidgets('the story shows the broken bridge', (tester) async {
    await _open(tester);

    expect(find.bySemanticsLabel('The bridge ahead is broken'), findsOneWidget);
    expect(find.byType(BridgeScene), findsNothing);
  });

  testWidgets('the first sentence leads straight to Write with Quick Facts', (
    tester,
  ) async {
    await _openBridge(tester);
    await _tryPiece(tester, 'for');
    await _tap(tester, 'Strengthen the Bridge');

    await _write(tester, _sentence(0, 'for'));

    expect(find.text(_factsTask), findsOneWidget);
    expect(find.text('Write now'), findsNothing);
  });

  testWidgets('saved progress from the old Quick Facts step reopens on '
      'Write with Quick Facts', (tester) async {
    await _open(
      tester,
      prefs: {
        'level2_resume_v1':
            '{"bridgeIndex":0,"written":[["I stayed inside, for it was '
            'raining."],[],[],[],[],[],[]],"stats":[]}',
      },
    );

    expect(find.text(_factsTask), findsOneWidget);
  });

  testWidgets('the placed piece keeps its comma', (tester) async {
    await _openBridge(tester);
    await _tryPiece(tester, 'for');

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('placed-word')),
        matching: find.text(', for'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('misspelt words are underlined and do not block', (tester) async {
    await _openBridge(tester);
    await _tryPiece(tester, 'for');
    await _tap(tester, 'Strengthen the Bridge');

    await tester.enterText(find.byType(TextField), 'The dogg ran, for I came.');
    await tester.pump();

    final context = tester.element(find.byType(WritingPanel));
    final controller = tester
        .widget<TextField>(find.byType(TextField))
        .controller!;
    final span = controller.buildTextSpan(
      context: context,
      withComposing: false,
    );
    final marked = span.children!
        .whereType<TextSpan>()
        .where((s) => s.style?.decoration == TextDecoration.underline)
        .map((s) => s.text);
    expect(marked, ['dogg']);

    await _tap(tester, 'Submit');
    expect(find.text('Quick Facts'), findsOneWidget);
  });

  test('every failure has a message', () {
    for (final failure in CheckFailure.values) {
      expect(checkMessage(failure, 'for', WordRule.fanboys), isNotEmpty);
    }
    expect(
      checkMessage(CheckFailure.comma, 'because', WordRule.joining),
      contains('after the part'),
    );
  });

  test('findQuickFact prefers the longest word', () {
    const facts = [
      QuickFact(word: 'as', rule: QuickFactRule.joining),
      QuickFact(word: 'as a result', rule: QuickFactRule.linking),
    ];
    expect(findQuickFact('We won; as a result, we sang.', facts), facts[1]);
    expect(findQuickFact('We won as we sang.', facts), facts[0]);
    expect(findQuickFact('We won.', facts), isNull);
  });
}
