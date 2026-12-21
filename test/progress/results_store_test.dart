import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bridgeit/progress/results_store.dart';
import 'package:bridgeit/content/models.dart';

Future<ResultsStore> _store(Map<String, Object> prefs) async {
  SharedPreferences.setMockInitialValues(prefs);
  return ResultsStore(await SharedPreferences.getInstance());
}

void main() {
  test(
    'new orders contain every bridge once and survive reload and replay',
    () async {
      for (var i = 0; i < 32; i++) {
        final store = await _store({});
        final order = await store.level2Order(completed: false);
        expect(order, unorderedEquals(fanboys));
        expect(order, isNot(orderedEquals(fanboys)));
        final prefs = await SharedPreferences.getInstance();
        await prefs.reload();
        await store.clearLevel2Resume();
        expect(await ResultsStore(prefs).level2Order(completed: true), order);
      }
    },
  );

  test(
    'legacy progress and completed results retain their original order',
    () async {
      for (final seed in [
        {
          'level2_resume_v1':
              '{"bridgeIndex":3,"written":[["Existing response."]]}',
        },
        {'results_v1': '{"2":{"bridges":[]}}'},
      ]) {
        final store = await _store(seed);
        expect(await store.level2Order(completed: false), fanboys);
      }
      expect(await (await _store({})).level2Order(completed: true), fanboys);
    },
  );

  test(
    'invalid order recovers the sequence recorded with student work',
    () async {
      final store = await _store({'level2_order_v1': List.filled(7, 'and')});
      final order = fanboys.reversed.toList();
      await store.saveLevel2Resume(
        Level2Resume(
          bridgeIndex: 2,
          bridgeId: order[2],
          written: [
            [],
            [],
            ['Existing response.'],
          ],
          stats: [
            for (final id in order) {'conjunction': id},
          ],
        ),
      );
      expect(await store.level2Order(completed: false), order);
      expect(store.level2Resume!.bridgeId, order[2]);
      expect(store.level2Resume!.written[2], ['Existing response.']);
    },
  );

  test('starts with no profile', () async {
    expect((await _store({})).profile, isNull);
  });

  test('saves a trimmed profile that survives a restart', () async {
    final store = await _store({});
    await store.saveProfile('  Ana ', ' Grade 7 ');
    expect(store.profile!.name, 'Ana');

    final prefs = await SharedPreferences.getInstance();
    final reloaded = ResultsStore(prefs).profile!;
    expect(reloaded.name, 'Ana');
    expect(reloaded.section, 'Grade 7');
  });

  test('level 2 resume survives a restart and can be cleared', () async {
    final store = await _store({});
    expect(store.level2Resume, isNull);

    await store.saveLevel2Resume(
      const Level2Resume(
        bridgeIndex: 1,
        written: [
          ['One.', 'Two.'],
          [],
        ],
      ),
    );
    final prefs = await SharedPreferences.getInstance();
    final resume = ResultsStore(prefs).level2Resume!;
    expect(resume.bridgeIndex, 1);
    expect(resume.written, [
      ['One.', 'Two.'],
      <String>[],
    ]);

    await store.clearLevel2Resume();
    expect(store.level2Resume, isNull);
  });

  test('the first result of a level is kept', () async {
    final store = await _store({});
    expect(store.results, isEmpty);

    await store.saveResult(1, {'plays': 3});
    await store.saveResult(1, {'plays': 9});
    await store.saveResult(2, {'bridges': []});

    expect(store.results['1'], {'plays': 3});
    expect(store.results.keys, ['1', '2']);
  });

  test('corrupt results read as none', () async {
    for (final bad in ['{not json', '[]']) {
      final store = await _store({'results_v1': bad});
      expect(store.results, isEmpty, reason: bad);
    }
  });

  test('corrupt level 2 resume reads as a fresh start', () async {
    for (final bad in [
      '{not json',
      '[]',
      '{"bridgeIndex":"x","written":[]}',
      '{"bridgeIndex":1,"written":[1]}',
    ]) {
      final store = await _store({'level2_resume_v1': bad});
      expect(store.level2Resume, isNull, reason: bad);
    }
  });

  test('each Level 3 place written about is remembered once', () async {
    final store = await _store({});
    expect(store.level3Done, isEmpty);
    await store.markLevel3Done('saud');
    await store.markLevel3Done('paoay');
    await store.markLevel3Done('saud');
    expect(store.level3Done, {'saud', 'paoay'});
    final prefs = await SharedPreferences.getInstance();
    expect(ResultsStore(prefs).level3Done, {'saud', 'paoay'});
  });

  test('corrupt profile JSON reads as no profile', () async {
    for (final bad in ['{not json', '[]', '{"name":1,"section":"A"}']) {
      expect((await _store({'profile_v1': bad})).profile, isNull, reason: bad);
    }
  });

  test(
    'the Level 3 place and draft are kept, and a corrupt one reads as none',
    () async {
      final store = await _store({});
      expect(store.level3Resume, isNull);
      await store.saveLevel3Resume(
        const Level3Resume(placeId: 'saud', draft: 'We went.'),
      );
      expect(store.level3Resume?.placeId, 'saud');
      expect(store.level3Resume?.draft, 'We went.');
      await store.clearLevel3Resume();
      expect(store.level3Resume, isNull);
      expect(
        (await _store({'level3_resume_v1': '{nope'})).level3Resume,
        isNull,
      );
    },
  );
}
