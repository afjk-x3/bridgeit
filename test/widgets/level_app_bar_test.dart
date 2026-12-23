import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bridgeit/content/content_repository.dart';
import 'package:bridgeit/progress/sound_settings.dart';
import 'package:bridgeit/theme/app_theme.dart';
import 'package:bridgeit/widgets/level_app_bar.dart';

void main() {
  testWidgets('long level and place names show in full', (tester) async {
    await (FontLoader(
      'Nunito',
    )..addFont(rootBundle.load('assets/fonts/Nunito-Variable.ttf'))).load();
    SharedPreferences.setMockInitialValues({});
    final sound = SoundSettings(await SharedPreferences.getInstance());
    final content = parseGameContent(
      (await tester.runAsync(
        () => rootBundle.loadString('assets/content/levels.json'),
      ))!,
    );
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.view.devicePixelRatio = 1;

    for (final (width, scale) in [(411.0, 1.0), (320.0, 1.0), (320.0, 1.3)]) {
      tester.view.physicalSize = Size(width, 640);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      for (final (level, title) in [
        (1, 'Conjunction Theme Song'),
        for (final place in content.level3.places) (3, place.name),
      ]) {
        await tester.pumpWidget(
          ChangeNotifierProvider.value(
            value: sound,
            child: MaterialApp(
              theme: buildAppTheme(),
              home: Builder(
                builder: (context) =>
                    Scaffold(appBar: levelAppBar(context, level, title)),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final reason = '$title at $width x$scale';
        expect(tester.takeException(), isNull, reason: reason);
        final line = find.text(title);
        final box = tester.getRect(line);
        expect(
          box.right,
          lessThanOrEqualTo(tester.getRect(find.byTooltip('Sound on')).left),
          reason: reason,
        );
        expect(box.bottom, lessThanOrEqualTo(72), reason: reason);
        // Every word is whole and on one line.
        final paragraph = tester.renderObject<RenderParagraph>(line);
        expect(paragraph.overflow, TextOverflow.clip, reason: reason);
        for (final word in RegExp(r'\S+').allMatches(title)) {
          expect(
            paragraph.getBoxesForSelection(
              TextSelection(baseOffset: word.start, extentOffset: word.end),
            ),
            hasLength(1),
            reason: '${word[0]} in $reason',
          );
        }
      }
    }
  });
}
