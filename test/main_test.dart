import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bridgeit/main.dart' as app;

void main() {
  late Directory temp;

  /// Starts the real app, with [temp] or an error as the phone's temporary
  /// folder.
  Future<void> start(
    WidgetTester tester, {
    bool noFolder = false,
    Map<String, Object> prefs = const {},
  }) async {
    SharedPreferences.setMockInitialValues(prefs);
    // The bridge on the start screen loops.
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (noFolder) throw PlatformException(code: 'no folder');
      return temp.path;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await tester.runAsync(app.main);
    await tester.pump();
  }

  setUp(() => temp = Directory.systemTemp.createTempSync('bridgeit_test'));
  tearDown(() => temp.deleteSync(recursive: true));

  testWidgets('starting drops old copies of the sounds and nothing else', (
    tester,
  ) async {
    final stale = File(
      '${temp.path}/just_audio_cache/assets/assets/audio/voice/01.mp3',
    )..createSync(recursive: true);
    final other = File('${temp.path}/answers.pdf')..createSync();

    await start(tester);
    expect(stale.existsSync(), isFalse);
    expect(other.existsSync(), isTrue);
    expect(find.byTooltip('Play'), findsOneWidget);
  });

  testWidgets('progress from a test build is cleared once', (tester) async {
    await start(
      tester,
      prefs: {
        'unlocked_levels': ['2', '3'],
        'completed_levels': ['1', '2'],
        'profile_v1': '{"name":"Ana","section":"A"}',
        'sound_on_v1': false,
      },
    );
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), {'released_v1'});
    expect(find.byTooltip('Play'), findsOneWidget);
  });

  testWidgets('progress made since the release is kept', (tester) async {
    await start(
      tester,
      prefs: {
        'released_v1': true,
        'unlocked_levels': ['2'],
      },
    );
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('unlocked_levels'), ['2']);
  });

  testWidgets('the app starts before anything is cached', (tester) async {
    await start(tester);
    expect(find.byTooltip('Play'), findsOneWidget);
  });

  testWidgets('the app starts when the folder cannot be read', (tester) async {
    await start(tester, noFolder: true);
    expect(find.byTooltip('Play'), findsOneWidget);
  });
}
