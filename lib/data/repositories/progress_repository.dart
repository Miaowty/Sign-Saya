import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/domain.dart';

/// Persistence for [ProgressState].
abstract interface class ProgressRepository {
  Future<ProgressState> load({DateTime? now});
  Future<void> save(ProgressState state);
  Future<void> clear();
}

/// Legacy v1 SharedPreferences keys written by the old `StorageService`.
const List<String> legacyProgressKeys = [
  'signsaya_xp',
  'signsaya_streak',
  'signsaya_last_active_date',
  'signsaya_mastered_signs',
  'signsaya_completed_lessons',
  'signsaya_camera_tests',
];

/// Key under which the versioned (v2) JSON payload is stored.
const String progressV2Key = 'signsaya_progress_v2';

String _prefixLegacySignId(String id) {
  final trimmed = id.trim();
  if (trimmed.isEmpty) return '';
  if (trimmed.startsWith('asl_') || trimmed.startsWith('fsl_')) {
    return trimmed;
  }
  return 'asl_$trimmed';
}

int _coerceInt(Object? value, int fallback) {
  if (value is int) return value;
  if (value is double) return value.toInt();
  if (value is bool) return value ? 1 : 0;
  if (value is String) {
    return int.tryParse(value) ?? double.tryParse(value)?.toInt() ?? fallback;
  }
  if (value is num) return value.toInt();
  return fallback;
}

int _nonNegative(int value) => value < 0 ? 0 : value;

List<String> _coerceStringList(Object? value) {
  if (value == null) return const [];
  if (value is String) return value.isEmpty ? const [] : [value];
  if (value is Iterable) {
    return [
      for (final item in value)
        if (item != null && item.toString().isNotEmpty) item.toString(),
    ];
  }
  return [value.toString()];
}

DateOnly? _coerceDate(Object? value) {
  if (value is String) {
    final iso = DateOnly.tryParseIso(value);
    if (iso != null) return iso;
    final parsed = DateTime.tryParse(value);
    if (parsed != null) return DateOnly.fromDateTime(parsed);
    return null;
  }
  if (value is int) {
    // Epoch seconds (small numbers) or milliseconds since the epoch.
    final millis = value.abs() > 100000000000 ? value : value * 1000;
    return DateOnly.fromDateTime(DateTime.fromMillisecondsSinceEpoch(millis));
  }
  return null;
}

Object? _rawValue(Map<String, Object?> raw, String key, [String? shortKey]) {
  if (raw.containsKey(key)) return raw[key];
  if (shortKey != null && raw.containsKey(shortKey)) return raw[shortKey];
  return null;
}

/// Migrates the legacy v1 key/value map into a [ProgressState].
///
/// Values are coerced defensively: SharedPreferences (and backups or
/// hand-edited stores) may hand back ints, doubles, strings, bools or
/// `List<dynamic>` for any key. Unprefixed legacy sign ids gain the `asl_`
/// language prefix; already-prefixed `asl_`/`fsl_` ids are kept as-is.
///
/// The returned state's `today` is the parsed last-active date when present,
/// otherwise [today]. `xpToday` cannot be recovered from v1 (it only stored
/// lifetime XP), so it is set to the lifetime XP when the last-active date
/// is [today] and to 0 otherwise.
ProgressState migrateV1(Map<String, Object?> raw, DateOnly today) {
  final xp = _nonNegative(_coerceInt(_rawValue(raw, 'signsaya_xp', 'xp'), 0));
  final lastActive =
      _coerceDate(_rawValue(raw, 'signsaya_last_active_date', 'lastActive')) ??
      today;

  final mastered = <String>{
    for (final id in _coerceStringList(
      _rawValue(raw, 'signsaya_mastered_signs', 'masteredSigns'),
    ))
      if (_prefixLegacySignId(id).isNotEmpty) _prefixLegacySignId(id),
  };

  return ProgressState(
    today: lastActive,
    totalXp: xp,
    xpToday: lastActive == today ? xp : 0,
    streakDays: _nonNegative(
      _coerceInt(_rawValue(raw, 'signsaya_streak', 'streak'), 0),
    ),
    masteredSignIds: mastered,
    completedLessonIds:
        _coerceStringList(
          _rawValue(raw, 'signsaya_completed_lessons', 'completedLessons'),
        ).toSet(),
    cameraAttemptsPassed: _nonNegative(
      _coerceInt(_rawValue(raw, 'signsaya_camera_tests', 'cameraTests'), 0),
    ),
  );
}

/// Encodes [state] as a JSON-ready map. The domain types carry no
/// serialization of their own, so this lives with the repository.
Map<String, Object?> progressStateToJson(ProgressState state) {
  return {
    'version': 2,
    'totalXp': state.totalXp,
    'xpToday': state.xpToday,
    'today': state.today.toIso(),
    'streakDays': state.streakDays,
    'freezesHeld': state.freezesHeld,
    'lastFreezeGrantDate': state.lastFreezeGrantDate?.toIso(),
    'masteredSignIds': state.masteredSignIds.toList(),
    'completedLessonIds': state.completedLessonIds.toList(),
    'completedUnitIds': state.completedUnitIds.toList(),
    'cameraAttemptsPassed': state.cameraAttemptsPassed,
    'cameraAttemptsFailed': state.cameraAttemptsFailed,
    'lastHeartLossAt': state.lastHeartLossAt?.toIso8601String(),
    'heartsRemainingAtLastLoss': state.heartsRemainingAtLastLoss,
    'srsItems': {
      for (final entry in state.srsItems.entries)
        entry.key: {
          'signId': entry.value.signId,
          'box': entry.value.box,
          'dueAt': entry.value.dueAt.toIso8601String(),
          'graduated': entry.value.graduated,
        },
    },
  };
}

/// Decodes a map produced by [progressStateToJson]. Missing or malformed
/// fields fall back to [ProgressState.initial] defaults for [todayFallback]
/// instead of throwing, so a damaged payload degrades to a fresh state.
ProgressState progressStateFromJson(
  Map<String, Object?> json, {
  DateOnly? todayFallback,
}) {
  final fallback = todayFallback ?? DateOnly(1970, 1, 1);

  final srsItems = <String, SrsItem>{};
  final rawItems = json['srsItems'];
  if (rawItems is Map) {
    rawItems.forEach((key, value) {
      if (value is! Map) return;
      final signId = value['signId']?.toString() ?? key.toString();
      if (signId.isEmpty) return;
      final dueAt = DateTime.tryParse(value['dueAt']?.toString() ?? '');
      if (dueAt == null) return;
      final box = _coerceInt(value['box'], 1).clamp(1, 5).toInt();
      srsItems[signId] = SrsItem(
        signId: signId,
        box: box,
        dueAt: dueAt,
        graduated: value['graduated'] == true,
      );
    });
  }

  final lastHeartLossAt =
      json['lastHeartLossAt'] is String
          ? DateTime.tryParse(json['lastHeartLossAt'] as String)
          : null;

  return ProgressState(
    today: _coerceDate(json['today']) ?? fallback,
    totalXp: _nonNegative(_coerceInt(json['totalXp'], 0)),
    xpToday: _nonNegative(_coerceInt(json['xpToday'], 0)),
    streakDays: _nonNegative(_coerceInt(json['streakDays'], 0)),
    freezesHeld: _nonNegative(_coerceInt(json['freezesHeld'], 0)),
    lastFreezeGrantDate: _coerceDate(json['lastFreezeGrantDate']),
    masteredSignIds: _coerceStringList(json['masteredSignIds']).toSet(),
    completedLessonIds: _coerceStringList(json['completedLessonIds']).toSet(),
    completedUnitIds: _coerceStringList(json['completedUnitIds']).toSet(),
    cameraAttemptsPassed: _nonNegative(
      _coerceInt(json['cameraAttemptsPassed'], 0),
    ),
    cameraAttemptsFailed: _nonNegative(
      _coerceInt(json['cameraAttemptsFailed'], 0),
    ),
    lastHeartLossAt: lastHeartLossAt,
    heartsRemainingAtLastLoss:
        _coerceInt(
          json['heartsRemainingAtLastLoss'],
          maxHearts,
        ).clamp(0, maxHearts).toInt(),
    srsItems: srsItems,
  );
}

/// [ProgressRepository] backed by SharedPreferences.
///
/// The current format is a single versioned JSON payload under
/// [progressV2Key]. On first load, when only legacy v1 keys exist, the data
/// is migrated via [migrateV1], persisted as v2 (the v1 keys are left
/// intact), and returned. Loading never advances the stored date or streak:
/// day rollover belongs to activity, not to reads.
class SharedPreferencesProgressRepository implements ProgressRepository {
  @override
  Future<ProgressState> load({DateTime? now}) async {
    final today = DateOnly.fromDateTime(now ?? DateTime.now());
    final prefs = await SharedPreferences.getInstance();

    final rawV2 = prefs.getString(progressV2Key);
    if (rawV2 != null) {
      try {
        final decoded = jsonDecode(rawV2);
        if (decoded is Map<String, dynamic>) {
          return progressStateFromJson(decoded, todayFallback: today);
        }
      } catch (_) {
        // Corrupt v2 payload: fall through to v1 migration / initial state.
      }
    }

    final legacyRaw = <String, Object?>{};
    for (final key in legacyProgressKeys) {
      if (prefs.containsKey(key)) {
        legacyRaw[key] = prefs.get(key);
      }
    }
    if (legacyRaw.isNotEmpty) {
      final migrated = migrateV1(legacyRaw, today);
      // Persist the migrated v2 payload; v1 keys are intentionally left
      // intact so a downgrade could still read them.
      await prefs.setString(
        progressV2Key,
        jsonEncode(progressStateToJson(migrated)),
      );
      return migrated;
    }

    return ProgressState.initial(today);
  }

  @override
  Future<void> save(ProgressState state) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      progressV2Key,
      jsonEncode(progressStateToJson(state)),
    );
  }

  @override
  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    // Removing only the v2 key would resurrect legacy progress on the next
    // load (v1 would migrate again), so the v1 keys must go too. After this,
    // the next load returns ProgressState.initial.
    await prefs.remove(progressV2Key);
    for (final key in legacyProgressKeys) {
      await prefs.remove(key);
    }
  }
}
