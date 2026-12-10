import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/reference_pose.dart';

abstract interface class ReferencePoseRepository {
  Future<ReferencePose?> loadPose(String signId);

  Future<void> savePose(ReferencePose pose);

  Future<void> deletePose(String signId);

  Future<Set<String>> listCalibratedSignIds();
}

/// [ReferencePoseRepository] backed by SharedPreferences, storing each
/// pose as JSON under a `signsaya_pose_<signId>` key.
class SharedPreferencesReferencePoseRepository
    implements ReferencePoseRepository {
  static const String _keyPrefix = 'signsaya_pose_';

  String _keyFor(String signId) => '$_keyPrefix$signId';

  @override
  Future<ReferencePose?> loadPose(String signId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyFor(signId));
    if (raw == null) {
      return null;
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return null;
      }
      return ReferencePose.fromJson(decoded);
    } catch (_) {
      // Corrupt or invalid payload: treat as absent rather than crashing.
      return null;
    }
  }

  @override
  Future<void> savePose(ReferencePose pose) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyFor(pose.signId), jsonEncode(pose.toJson()));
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
