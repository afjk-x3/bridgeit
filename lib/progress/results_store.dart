import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../content/models.dart';

class Profile {
  const Profile({required this.name, required this.section});

  final String name;
  final String section;
}

/// Where a student stopped in Level 2. [written] holds each bridge's accepted
/// sentences, one list per bridge so far.
class Level2Resume {
  const Level2Resume({
    required this.bridgeIndex,
    this.bridgeId,
    required this.written,
    this.stats = const [],
  });

  final int bridgeIndex;
  final String? bridgeId;
  final List<List<String>> written;

  /// Each bridge's numbers for the report, one map per bridge so far.
  final List<Map<String, dynamic>> stats;
}

/// The last Level 3 place whose montage played through, so a returning
/// student picks up there. They may still choose another. [draft] is an entry typed in an older version, kept as saved.
class Level3Resume {
  const Level3Resume({required this.placeId, this.draft = ''});

  final String placeId;
  final String draft;
}

/// Owns what the student enters: their profile, shown on the answer report,
/// and their place in Levels 2 and 3.
class ResultsStore extends ChangeNotifier {
  ResultsStore(this._prefs) : _profile = _readProfile(_prefs);

  static const _profileKey = 'profile_v1';
  static const _level2Key = 'level2_resume_v1';
  static const _level3Key = 'level3_resume_v1';
  static const _level3DoneKey = 'level3_done_v1';
  static const _level1PlaysKey = 'level1_plays_v1';
  static const _resultsKey = 'results_v1';

  final SharedPreferences _prefs;
  Profile? _profile;

  Profile? get profile => _profile;

  /// Legacy saves use FANBOYS order. New installations sample uniformly
  /// from the other permutations and keep that draw across replays.
  Future<List<String>> level2Order({required bool completed}) async {
    const key = 'level2_order_v1';
    bool valid(List<String> ids) =>
        ids.length == fanboys.length && ids.toSet().containsAll(fanboys);

    final saved = _prefs.get(key);
    if (saved is List && saved.every((id) => id is String)) {
      final ids = saved.cast<String>();
      if (valid(ids)) return ids;
    }

    final resume = level2Resume;
    final recorded = [
      for (final row in resume?.stats ?? const <Map<String, dynamic>>[])
        if (row['conjunction'] is String) row['conjunction'] as String,
    ];
    final order = valid(recorded) ? recorded : [...fanboys];
    if (resume == null && !completed && !results.containsKey('2')) {
      do {
        order.shuffle();
      } while (listEquals(order, fanboys));
    }
    if (!await _prefs.setStringList(key, order)) {
      throw StateError('Could not save the bridge order.');
    }
    return order;
  }

  /// A corrupt value reads as a fresh start.
  Level2Resume? get level2Resume {
    final raw = _prefs.getString(_level2Key);
    if (raw == null) return null;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return Level2Resume(
        bridgeIndex: json['bridgeIndex'] as int,
        bridgeId: json['bridgeId'] as String?,
        written: [
          for (final bridge in json['written'] as List)
            [for (final sentence in bridge as List) sentence as String],
        ],
        stats: [
          for (final bridge in json['stats'] as List? ?? const [])
            bridge as Map<String, dynamic>,
        ],
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> saveLevel2Resume(Level2Resume resume) => _prefs.setString(
    _level2Key,
    jsonEncode({
      'bridgeIndex': resume.bridgeIndex,
      if (resume.bridgeId != null) 'bridgeId': resume.bridgeId,
      'written': resume.written,
      'stats': resume.stats,
    }),
  );

  Future<void> clearLevel2Resume() => _prefs.remove(_level2Key);

  /// A corrupt value reads as no place chosen yet.
  Level3Resume? get level3Resume {
    final raw = _prefs.getString(_level3Key);
    if (raw == null) return null;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return Level3Resume(
        placeId: json['placeId'] as String,
        draft: json['draft'] as String? ?? '',
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> saveLevel3Resume(Level3Resume resume) => _prefs.setString(
    _level3Key,
    jsonEncode({'placeId': resume.placeId, 'draft': resume.draft}),
  );

  Future<void> clearLevel3Resume() => _prefs.remove(_level3Key);

  /// Ids of the Level 3 places the student has finished.
  Set<String> get level3Done =>
      (_prefs.getStringList(_level3DoneKey) ?? const <String>[]).toSet();

  Future<void> markLevel3Done(String placeId) =>
      _prefs.setStringList(_level3DoneKey, {...level3Done, placeId}.toList());

  /// Full plays of the Level 1 song so far, kept when the student leaves.
  int get level1Plays => _prefs.getInt(_level1PlaysKey) ?? 0;

  Future<void> saveLevel1Plays(int plays) =>
      _prefs.setInt(_level1PlaysKey, plays);

  Future<void> clearLevel1Plays() => _prefs.remove(_level1PlaysKey);

  /// Finished levels' results for the report, keyed by level number. A
  /// corrupt value reads as no results.
  Map<String, dynamic> get results {
    final raw = _prefs.getString(_resultsKey);
    if (raw == null) return {};
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return {};
    }
  }

  /// Keeps the first completed attempt: a replay doesn't overwrite it.
  Future<void> saveResult(int level, Map<String, dynamic> result) async {
    final all = results;
    if (all.containsKey('$level')) return;
    all['$level'] = result;
    await _prefs.setString(_resultsKey, jsonEncode(all));
  }

  /// A corrupt value reads as no profile, so it can't brick the app.
  static Profile? _readProfile(SharedPreferences prefs) {
    final raw = prefs.getString(_profileKey);
    if (raw == null) return null;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return Profile(
        name: json['name'] as String,
        section: json['section'] as String,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> saveProfile(String name, String section) async {
    final profile = Profile(name: name.trim(), section: section.trim());
    await _prefs.setString(
      _profileKey,
      jsonEncode({'name': profile.name, 'section': profile.section}),
    );
    _profile = profile;
    notifyListeners();
  }
}
