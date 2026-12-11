import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/reference_pose.dart';

abstract interface class ReferencePoseRepository {
  Future<ReferencePose?> loadPose(String signId);

  Future<List<ReferencePose>> loadPoses(String signId);

  Future<Map<String, List<ReferencePose>>> loadAllPoses();

  Future<void> savePose(ReferencePose pose);

  Future<void> addPose(ReferencePose pose, {int maxSamples = 5});

  Future<void> deletePose(String signId);

  Future<Set<String>> listCalibratedSignIds();
}

/// [ReferencePoseRepository] backed by SharedPreferences, storing one or more
/// reference pose samples per sign under `signsaya_pose_<signId>`.
///
/// Backward-compatible with legacy single-object JSON payloads.
class SharedPreferencesReferencePoseRepository
    implements ReferencePoseRepository {
  static const String _keyPrefix = 'signsaya_pose_';

  String _keyFor(String signId) => '$_keyPrefix$signId';

  List<ReferencePose> _decodeList(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return [ReferencePose.fromJson(decoded)];
      }
      if (decoded is List) {
        final poses = <ReferencePose>[];
        for (final entry in decoded) {
          if (entry is Map<String, dynamic>) {
            try {
              poses.add(ReferencePose.fromJson(entry));
            } catch (_) {
              // Skip malformed entry while preserving valid samples.
            }
          }
        }
        return poses;
      }
      return const [];
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<List<ReferencePose>> loadPoses(String signId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyFor(signId));
    if (raw == null) {
      return const [];
    }
    return _decodeList(raw);
  }

  @override
  Future<ReferencePose?> loadPose(String signId) async {
    final poses = await loadPoses(signId);
    return poses.isEmpty ? null : poses.last;
  }

  @override
  Future<Map<String, List<ReferencePose>>> loadAllPoses() async {
    final prefs = await SharedPreferences.getInstance();
    final result = <String, List<ReferencePose>>{};
    for (final key in prefs.getKeys()) {
      if (!key.startsWith(_keyPrefix)) continue;
      final raw = prefs.getString(key);
      if (raw == null) continue;
      final poses = _decodeList(raw);
      if (poses.isNotEmpty) {
        result[key.substring(_keyPrefix.length)] = poses;
      }
    }
    return result;
  }

  @override
  Future<void> savePose(ReferencePose pose) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _keyFor(pose.signId),
      jsonEncode([pose.toJson()]),
    );
  }

  @override
  Future<void> addPose(ReferencePose pose, {int maxSamples = 5}) async {
    final existing = List<ReferencePose>.from(await loadPoses(pose.signId));
    existing.add(pose);
    final trimmed = existing.length > maxSamples
        ? existing.sublist(existing.length - maxSamples)
        : existing;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _keyFor(pose.signId),
      jsonEncode(trimmed.map((p) => p.toJson()).toList(growable: false)),
    );
  }

  @override
  Future<void> deletePose(String signId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyFor(signId));
  }

  @override
  Future<Set<String>> listCalibratedSignIds() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs
        .getKeys()
        .where((key) => key.startsWith(_keyPrefix))
        .map((key) => key.substring(_keyPrefix.length))
        .toSet();
  }
}
