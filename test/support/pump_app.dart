import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bridgeit/app.dart';
import 'package:bridgeit/content/content_repository.dart';
import 'package:bridgeit/content/lexicon.dart';
import 'package:bridgeit/progress/progress_store.dart';
import 'package:bridgeit/progress/results_store.dart';
import 'package:bridgeit/progress/sound_settings.dart';
import 'package:bridgeit/report/answer_sender.dart';

import 'fake_player.dart';

/// Records what would go to the share sheet, without touching the platform.
class FakeSender extends AnswerSender {
  FakeSender({this.fails = false});

  final bool fails;
  Map<String, dynamic>? sent;

  @override
  Future<void> send(ResultsStore store) async {
    if (fails) throw Exception('no share sheet');
    sent = store.results;
  }
}

const _profile = {'profile_v1': '{"name":"Ana","section":"A"}'};

/// Pumps the real app (real levels.json, mock prefs) on a phone-sized surface.
/// A saved profile skips the welcome screen unless [newStudent] is true.
Future<void> pumpApp(
  WidgetTester tester, {
  Map<String, Object> prefs = const {},
  bool newStudent = false,
  bool silentSong = false,
  AnswerSender sender = const AnswerSender(),
  AudioPlayer Function() newPlayer = FakePlayer.new,
}) async {
  tester.view.physicalSize = const Size(411, 891);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  // The car loops on Start and Welcome, which pumpAndSettle would wait out.
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  SharedPreferences.setMockInitialValues({
    if (!newStudent) ..._profile,
    ...prefs,
  });
  final (content, progress, results, sound, writing) = (await tester.runAsync(
    () async {
      final json = jsonDecode(
        await rootBundle.loadString('assets/content/levels.json'),
      );
      // Screen tests advance fake time without a native audio engine.
      if (silentSong) json['level1']['audioAsset'] = null;
      final content = parseGameContent(jsonEncode(json));
      final shared = await SharedPreferences.getInstance();
      return (
        content,
        ProgressStore(shared, content.unlockCodes),
        ResultsStore(shared),
        SoundSettings(shared),
        await loadWritingTools(rootBundle, content),
      );
    },
  ))!;
  await tester.pumpWidget(
    BridgeItApp(
      content: content,
      progress: progress,
      results: results,
      sound: sound,
      writing: writing,
      sender: sender,
      newPlayer: newPlayer,
    ),
  );
}

/// Taps play on the start screen, then Next past a returning student's
/// greeting, to reach the level menu. A new student stays on the greeting.
Future<void> openMenu(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Play'));
  await tester.pumpAndSettle();
  if (find.textContaining('Hi, Bridge Builder!').evaluate().isNotEmpty) return;
  await tester.tap(find.text('Next'));
  await tester.pumpAndSettle();
}
