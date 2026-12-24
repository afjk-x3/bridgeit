import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bridgeit/content/models.dart';
import 'package:bridgeit/progress/progress_store.dart';
import 'package:bridgeit/progress/results_store.dart';
import 'package:bridgeit/screens/level3_screen.dart';
import 'package:bridgeit/screens/start_screen.dart';
import 'package:bridgeit/widgets/montage_player.dart';
import 'package:bridgeit/widgets/send_answers_button.dart';
import 'package:bridgeit/widgets/unlock_code_form.dart';

import '../support/pump_app.dart';

const _wrongCode = "That code didn't work. Check with your teacher.";

Future<void> _open(WidgetTester tester) async {
  await pumpApp(
    tester,
    prefs: {
      'unlocked_levels': ['3'],
    },
  );
  await openMenu(tester);
  await tester.tap(find.text('Travelogue'));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text));
  await tester.pumpAndSettle();
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

Level3Content _content(WidgetTester tester) =>
    tester.element(find.byType(Level3Screen)).read<GameContent>().level3;

Future<void> _reachMap(WidgetTester tester) async {
  await _open(tester);
  await _tap(tester, 'Next');
  await _tap(tester, 'Proceed');
}

/// Chooses the first place. The montage loops, so only pump its frames.
/// Picks Saud Beach on the map and drives there.
Future<void> _driveToSaud(WidgetTester tester) => _driveTo(tester, 'saud');

Future<void> _driveTo(WidgetTester tester, String id) async {
  final pin = find.byKey(ValueKey('pin-$id'));
  await tester.ensureVisible(pin);
  await tester.pump();
  await tester.tap(pin);
  await tester.pump();
  await tester.tap(find.textContaining('Drive to'));
  await tester.pump();
  await tester.pump(const Duration(seconds: 2));
  await tester.pump();
}

Future<void> _reachMontage(WidgetTester tester) async {
  await _reachMap(tester);
  await _driveToSaud(tester);
}

Future<void> _pumpPass(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 600));
  }
}

Future<void> _reachCode(WidgetTester tester) async {
  await _reachMontage(tester);
  await _montageToCode(tester);
}

Future<void> _montageToCode(WidgetTester tester) async {
  await _pumpPass(tester);
  await tester.tap(find.text('Next'));
  await tester.pumpAndSettle();
  await _tap(tester, 'Next');
  await _tap(tester, 'Next');
}

String? _savedPlace(WidgetTester tester) => tester
    .element(find.byType(Level3Screen))
    .read<ResultsStore>()
    .level3Resume
    ?.placeId;

/// Opens Level 3 as a student who has watched Saud Beach but has no code yet.
Future<void> _reopenAtSaud(WidgetTester tester) async {
  await pumpApp(
    tester,
    prefs: {
      'unlocked_levels': ['3'],
      'level3_resume_v1': '{"placeId":"saud","draft":""}',
    },
  );
  await openMenu(tester);
  await tester.tap(find.text('Travelogue'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('toll gate, then the crossing, then the map', (tester) async {
    await _open(tester);
    expect(find.textContaining('toll gate'), findsOneWidget);

    await _tap(tester, 'Next');
    expect(find.textContaining('I have finally crossed'), findsOneWidget);
    expect(find.textContaining('Tap the map'), findsNothing);
    expect(
      find.byWidgetPredicate((w) => w is BridgeStrip && w.crossed),
      findsOneWidget,
    );

    await _tap(tester, 'Proceed');
    expect(find.text("LET'S EXPLORE TOGETHER!"), findsOneWidget);
    for (final place in _content(tester).places) {
      expect(find.text(place.name), findsOneWidget);
    }
  });

  testWidgets('a pin opens that place with its first caption', (tester) async {
    await _reachMontage(tester);

    final place = _content(tester).places.first;
    expect(find.text(place.pictures.first.caption), findsOneWidget);
    expect(find.text('Next'), findsNothing);
  });

  testWidgets('the montage shows its place, progress and a way back to the '
      'map', (tester) async {
    await _reachMontage(tester);
    final place = _content(tester).places.first;

    expect(
      find.descendant(of: find.byType(AppBar), matching: find.text(place.name)),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('Photo 1 of ${place.pictures.length}'),
      findsOneWidget,
    );

    await tester.tap(find.text('Map'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text("LET'S EXPLORE TOGETHER!"), findsOneWidget);
  });

  testWidgets('captions change and Next appears after one pass', (
    tester,
  ) async {
    await _reachMontage(tester);
    final pictures = _content(tester).places.first.pictures;

    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text(pictures[1].caption), findsOneWidget);
    expect(find.text('Next'), findsNothing);

    await _pumpPass(tester);
    expect(find.text('Next'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.textContaining('I hope you will too.'), findsOneWidget);
  });

  testWidgets('the instructions state the limits from content', (tester) async {
    await _reachMontage(tester);
    await _pumpPass(tester);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    await _tap(tester, 'Next');

    expect(find.textContaining('5 to 7 sentences'), findsOneWidget);
    expect(
      find.textContaining('at least 4 coordinating conjunctions'),
      findsOneWidget,
    );
    expect(
      find.textContaining('a comma before each conjunction'),
      findsOneWidget,
    );
    expect(
      find.textContaining('On the answer sheet from your teacher'),
      findsOneWidget,
    );
    expect(find.textContaining('then enter the code'), findsOneWidget);
  });

  testWidgets('the right code saves the place and time, and ends the level', (
    tester,
  ) async {
    await _reachCode(tester);
    final context = tester.element(find.byType(Level3Screen));
    final progress = context.read<ProgressStore>();
    final results = context.read<ResultsStore>();
    var completions = 0;
    progress.addListener(() => completions++);

    await tester.enterText(find.byType(TextField), '  fInIsh3 ');
    final submit = tester
        .widget<FilledButton>(find.widgetWithText(FilledButton, 'Submit'))
        .onPressed!;
    final form = tester.widget<CodeForm>(find.byType(CodeForm));
    submit();
    // The field is now empty, so a second tap mid-save submits a blank. The
    // mock save ends before a frame could show the error, so ask the form.
    expect(form.onSubmit(''), isTrue);
    await tester.pumpAndSettle();

    expect(find.textContaining('Congratulations'), findsOneWidget);
    expect(completions, 1);
    expect(progress.isCompleted(3), isTrue);
    expect(results.level3Done, {'saud'});
    expect(results.level3Resume, isNull);
    expect(results.results['3'], {
      'place': 'Saud Beach, Pagudpud',
      'activeMs': isA<int>(),
    });
    expect(find.byType(SendAnswersButton), findsNothing);
    expect(find.byTooltip('Journey'), findsNothing);

    await _tap(tester, 'Back to levels');
    expect(find.text('Choose a level'), findsOneWidget);
  });

  testWidgets('a wrong or blank code changes nothing', (tester) async {
    await _reachCode(tester);
    final prefs = await SharedPreferences.getInstance();
    Map<String, Object?> saved() => {
      for (final key in prefs.getKeys()) key: prefs.get(key),
    };
    final before = saved();

    // BRIDGE3 unlocks the level but doesn't finish it.
    for (final code in ['   ', 'NOPE', 'BRIDGE3']) {
      await tester.enterText(find.byType(TextField), code);
      await tester.pump();
      expect(find.text(_wrongCode), findsNothing);
      await _tap(tester, 'Submit');
      expect(find.text(_wrongCode), findsOneWidget);
      expect(find.byType(CodeForm), findsOneWidget);
      expect(saved(), before);
    }
  });

  testWidgets('a second place needs the code again', (tester) async {
    await _reachCode(tester);
    await tester.enterText(find.byType(TextField), 'FINISH3');
    await _tap(tester, 'Submit');
    await _tap(tester, 'Back to levels');

    await _tap(tester, 'Travelogue');
    await _tap(tester, 'Next');
    await _tap(tester, 'Proceed');
    await _driveTo(tester, 'bangui');
    await _montageToCode(tester);
    final results = tester
        .element(find.byType(Level3Screen))
        .read<ResultsStore>();
    await _tap(tester, 'Submit');
    expect(find.text(_wrongCode), findsOneWidget);
    expect(results.level3Done, {'saud'});

    await tester.enterText(find.byType(TextField), 'FINISH3');
    await _tap(tester, 'Submit');
    expect(find.textContaining('Congratulations'), findsOneWidget);
    expect(results.level3Done, {'saud', 'bangui'});
  });

  testWidgets('the map and montage fit a 360x640 phone', (tester) async {
    await _open(tester);
    tester.view.physicalSize = const Size(360, 640);
    await tester.pump();
    await _tap(tester, 'Next');
    await _tap(tester, 'Proceed');
    expect(tester.takeException(), isNull);

    await _driveToSaud(tester);
    await _pumpPass(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the code form fits a small phone with large text and the '
      'keyboard open', (tester) async {
    await _reachCode(tester);
    tester.view.physicalSize = const Size(320, 640);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'NOPE');
    await _tap(tester, 'Submit');
    expect(tester.takeException(), isNull);
    expect(find.text(_wrongCode), findsOneWidget);

    await tester.ensureVisible(find.byType(TextField));
    await tester.pumpAndSettle();
    expect(find.byType(TextField).hitTestable(), findsOneWidget);
    await tester.ensureVisible(find.text('Submit'));
    await tester.pumpAndSettle();
    expect(find.text('Submit').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Drive to stops taking taps once the car sets off', (
    tester,
  ) async {
    await _reachMap(tester);
    final pin = find.byKey(const ValueKey('pin-saud'));
    await tester.ensureVisible(pin);
    await tester.pump();
    await tester.tap(pin);
    await tester.pump();
    final drive = find.ancestor(
      of: find.textContaining('Drive to'),
      matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
    );
    await tester.tap(drive);
    await tester.pump();

    expect(tester.widget<ButtonStyleButton>(drive).onPressed, isNull);
  });

  testWidgets('back from the code screen returns to the instructions', (
    tester,
  ) async {
    await _reachCode(tester);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(CodeForm), findsNothing);
    expect(find.byType(Level3Screen), findsOneWidget);
    expect(find.text('YOUR ENTRY NEEDS'), findsOneWidget);

    await _tap(tester, 'Next');
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('YOUR ENTRY NEEDS'), findsOneWidget);
  });

  testWidgets('after one pass the place is saved, and Map stays beside Next', (
    tester,
  ) async {
    await _reachMontage(tester);
    expect(find.text('Next'), findsNothing);

    await _pumpPass(tester);
    expect(find.text('Next'), findsOneWidget);
    expect(_savedPlace(tester), 'saud');

    await tester.tap(find.text('Map'));
    await tester.pumpAndSettle();
    expect(find.text("LET'S EXPLORE TOGETHER!"), findsOneWidget);
  });

  testWidgets('a returning student can choose another place and finish it', (
    tester,
  ) async {
    await _reopenAtSaud(tester);
    expect(find.text('Saud Beach, Pagudpud'), findsOneWidget);

    await _tap(tester, 'Choose another place');
    await _driveTo(tester, 'bangui');
    // Not watched in full yet, so the earlier place is still the saved one.
    expect(_savedPlace(tester), 'saud');
    await _montageToCode(tester);
    expect(_savedPlace(tester), 'bangui');

    await tester.enterText(find.byType(TextField), 'FINISH3');
    await _tap(tester, 'Submit');
    expect(
      tester.element(find.byType(Level3Screen)).read<ResultsStore>().level3Done,
      {'bangui'},
    );
  });

  testWidgets('Watch again offers Next at once and returns to instructions', (
    tester,
  ) async {
    await _reopenAtSaud(tester);
    expect(
      tester.getCenter(find.text('Watch again')).dx,
      lessThan(tester.getCenter(find.text('Next')).dx),
    );

    await tester.tap(find.text('Watch again'));
    await tester.pump();
    expect(find.byType(MontagePlayer), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('YOUR ENTRY NEEDS'), findsOneWidget);
    expect(_savedPlace(tester), 'saud');

    await tester.tap(find.text('Watch again'));
    await tester.pump();
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('YOUR ENTRY NEEDS'), findsOneWidget);
  });

  testWidgets('a held place with an old draft reopens at its instructions', (
    tester,
  ) async {
    await pumpApp(
      tester,
      prefs: {
        'unlocked_levels': ['3'],
        'level3_resume_v1':
            '{"placeId":"saud","draft":"We went to the dunes."}',
      },
    );
    await openMenu(tester);
    await tester.tap(find.text('Travelogue'));
    await tester.pumpAndSettle();

    expect(find.text('YOUR ENTRY NEEDS'), findsOneWidget);
    await _tap(tester, 'Next');
    expect(find.byType(CodeForm), findsOneWidget);
    expect(
      tester
          .element(find.byType(Level3Screen))
          .read<ResultsStore>()
          .level3Resume
          ?.draft,
      'We went to the dunes.',
    );

    await tester.enterText(find.byType(TextField), 'FINISH3');
    await _tap(tester, 'Submit');
    expect(
      tester.element(find.byType(Level3Screen)).read<ResultsStore>().level3Done,
      {'saud'},
    );
  });

  testWidgets('a draft held for a removed place is kept for the next place', (
    tester,
  ) async {
    await pumpApp(
      tester,
      prefs: {
        'unlocked_levels': ['3'],
        'level3_resume_v1':
            '{"placeId":"la_paz","draft":"We went to the dunes."}',
      },
    );
    await openMenu(tester);
    await tester.tap(find.text('Travelogue'));
    await tester.pumpAndSettle();

    // The old place is gone, so the student starts at the toll gate again.
    expect(find.textContaining('toll gate'), findsOneWidget);
    await _tap(tester, 'Next');
    await _tap(tester, 'Proceed');
    await _driveToSaud(tester);
    await _pumpPass(tester);

    final saved = tester
        .element(find.byType(Level3Screen))
        .read<ResultsStore>()
        .level3Resume;
    expect(saved?.placeId, 'saud');
    expect(saved?.draft, 'We went to the dunes.');
  });

  for (final (label, prefs) in [
    (
      'saved by place id',
      <String, Object>{
        'level3_done_v1': ['saud'],
      },
    ),
    (
      'an older install that kept only the first place name',
      <String, Object>{'results_v1': '{"3":{"place":"Saud Beach, Pagudpud"}}'},
    ),
  ]) {
    testWidgets('the map checks a finished place: $label', (tester) async {
      await pumpApp(
        tester,
        prefs: {
          'unlocked_levels': ['3'],
          ...prefs,
        },
      );
      await openMenu(tester);
      await tester.tap(find.text('Travelogue'));
      await tester.pumpAndSettle();
      await _tap(tester, 'Next');
      await _tap(tester, 'Proceed');

      expect(find.byKey(const ValueKey('done-saud')), findsOneWidget);
      expect(find.byKey(const ValueKey('done-bangui')), findsNothing);
    });
  }

  testWidgets('the ending signs fit a small phone with large text', (
    tester,
  ) async {
    await (FontLoader(
      'Nunito',
    )..addFont(rootBundle.load('assets/fonts/Nunito-Variable.ttf'))).load();
    await _reachCode(tester);
    tester.view.physicalSize = const Size(320, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'FINISH3');
    await _tap(tester, 'Submit');
    expect(find.textContaining('Congratulations'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the instructions and replay fit a small phone with large text', (
    tester,
  ) async {
    await (FontLoader(
      'Nunito',
    )..addFont(rootBundle.load('assets/fonts/Nunito-Variable.ttf'))).load();
    await _reopenAtSaud(tester);
    tester.view.physicalSize = const Size(320, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    expect(find.text('Watch again').hitTestable(), findsOneWidget);
    expect(find.text('Next').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
    // SHOT

    await tester.tap(find.text('Watch again'));
    await tester.pump();
    expect(find.text('Map').hitTestable(), findsOneWidget);
    expect(find.text('Next').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
