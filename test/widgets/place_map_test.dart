import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bridgeit/content/models.dart';
import 'package:bridgeit/theme/app_theme.dart';
import 'package:bridgeit/widgets/place_map.dart';

Place _place(String id, String name) =>
    Place(id: id, name: name, pinX: 0, pinY: 0, pictures: const []);

// Content order, as in levels.json.
final _places = [
  _place('paoay', 'San Agustin Church of Paoay'),
  _place('fort_ilocandia', 'Fort Ilocandia'),
  _place('saud', 'Saud Beach, Pagudpud'),
  _place('bell_tower', 'Laoag Sinking Bell Tower'),
  _place('bangui', 'Bangui Windmills'),
];

Future<List<Place>> _pump(
  WidgetTester tester, {
  Size? size,
  Set<String> finished = const {},
}) async {
  if (size != null) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }
  final chosen = <Place>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      home: Scaffold(
        body: PlaceMap(
          places: _places,
          onChosen: chosen.add,
          finished: finished,
        ),
      ),
    ),
  );
  return chosen;
}

FilledButton _drive(WidgetTester tester) =>
    tester.widget<FilledButton>(find.byType(FilledButton));

void main() {
  test('places run north to south; unknown ids come last', () {
    final order = mapOrder([..._places, _place('vigan', 'Vigan')]);
    expect(order.first.id, 'saud');
    expect(order[4].id, 'paoay');
    expect(order.last.id, 'vigan');
    expect(order.map((p) => p.id).take(5), northToSouth);
  });

  testWidgets('Drive waits for a place, then drives there', (tester) async {
    final chosen = await _pump(tester);
    expect(find.text('Choose a place'), findsOneWidget);
    expect(_drive(tester).onPressed, isNull);

    await tester.tap(find.byKey(const ValueKey('pin-bangui')));
    await tester.pump();
    expect(find.text('Drive to Bangui Windmills'), findsOneWidget);
    expect(chosen, isEmpty);

    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(chosen.single.id, 'bangui');
  });

  testWidgets('places already written about carry a check mark', (
    tester,
  ) async {
    await _pump(tester, finished: {'saud', 'paoay'});
    expect(find.byKey(const ValueKey('done-saud')), findsOneWidget);
    expect(find.byKey(const ValueKey('done-paoay')), findsOneWidget);
    expect(find.byKey(const ValueKey('done-bangui')), findsNothing);
    expect(
      find.bySemanticsLabel(RegExp(r'Saud Beach, Pagudpud, finished')),
      findsOneWidget,
    );
  });

  testWidgets('no place is checked before any is finished', (tester) async {
    await _pump(tester);
    expect(find.byIcon(Icons.check), findsNothing);
  });

  testWidgets('every place is reachable on a 360x640 phone', (tester) async {
    await _pump(tester, size: const Size(360, 640));
    expect(tester.takeException(), isNull);
    for (final place in _places) {
      final pin = find.byKey(ValueKey('pin-${place.id}'));
      await tester.ensureVisible(pin);
      await tester.pumpAndSettle();
      expect(pin.hitTestable(), findsOneWidget, reason: place.id);
    }
    expect(find.byType(FilledButton).hitTestable(), findsOneWidget);
  });

  testWidgets('every place shows without scrolling on a standard phone', (
    tester,
  ) async {
    // Real glyph widths, so cards are their phone height.
    final nunito = rootBundle.load('assets/fonts/Nunito-Variable.ttf');
    await (FontLoader('Nunito')..addFont(nunito)).load();
    tester.view.physicalSize = const Size(411, 891);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // The map step: header 72, 16 px padding, title banner about 70.
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          appBar: AppBar(toolbarHeight: 72),
          body: Padding(
            padding: const EdgeInsets.fromLTRB(16, 86, 16, 16),
            child: PlaceMap(places: _places, onChosen: (_) {}),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final scroll = tester.state<ScrollableState>(find.byType(Scrollable));
    expect(scroll.position.maxScrollExtent, 0);
    for (final place in _places) {
      expect(
        find.byKey(ValueKey('pin-${place.id}')).hitTestable(),
        findsOneWidget,
        reason: place.id,
      );
    }
  });

  testWidgets('long place names wrap in full on a 360 phone', (tester) async {
    // Real glyph widths: the test font's squares wrap far sooner.
    final nunito = rootBundle.load('assets/fonts/Nunito-Variable.ttf');
    await (FontLoader('Nunito')..addFont(nunito)).load();
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          // The map step's own padding.
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: PlaceMap(places: _places, onChosen: (_) {}),
          ),
        ),
      ),
    );
    for (final place in _places) {
      final name = find.text(place.name);
      await tester.ensureVisible(name);
      await tester.pumpAndSettle();
      final paragraph = tester.renderObject<RenderParagraph>(name);
      expect(paragraph.didExceedMaxLines, isFalse, reason: place.name);
    }
    expect(tester.takeException(), isNull);
  });
}
