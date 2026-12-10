import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_progress.dart';

class StorageService {
  static const String _keyXp = 'signsaya_xp';
  static const String _keyStreak = 'signsaya_streak';
  static const String _keyLastActiveDate = 'signsaya_last_active_date';
  static const String _keyMasteredSigns = 'signsaya_mastered_signs';
  static const String _keyCompletedLessons = 'signsaya_completed_lessons';
  static const String _keyCameraTests = 'signsaya_camera_tests';

  static Future<UserProgress> loadProgress() async {
    final prefs = await SharedPreferences.getInstance();

    final xp = prefs.getInt(_keyXp) ?? 0;
    final streak = prefs.getInt(_keyStreak) ?? 1;
    final lastActive = prefs.getString(_keyLastActiveDate) ?? '';
    final masteredList = prefs.getStringList(_keyMasteredSigns) ?? [];
    final completedList = prefs.getStringList(_keyCompletedLessons) ?? [];
    final cameraTests = prefs.getInt(_keyCameraTests) ?? 0;

    // Check streak
    final now = DateTime.now();
    final todayIso = "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
    int currentStreak = streak;

    if (lastActive.isNotEmpty && lastActive != todayIso) {
      try {
        final lastDate = DateTime.parse(lastActive);
        final differenceDays = now.difference(lastDate).inDays;
        if (differenceDays > 1) {
          currentStreak = 1; // Streak reset if missed a day
        } else if (differenceDays == 1) {
          currentStreak += 1; // Increment streak for next consecutive day
        }
      } catch (_) {}
    }

    return UserProgress(
      xp: xp,
      streakDays: currentStreak,
      lastActiveDateIso: todayIso,
      masteredSignIds: masteredList.toSet(),
      completedLessonIds: completedList.toSet(),
      cameraTestsPassed: cameraTests,
    );
  }

  static Future<void> saveProgress(UserProgress progress) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyXp, progress.xp);
    await prefs.setInt(_keyStreak, progress.streakDays);
    await prefs.setString(_keyLastActiveDate, progress.lastActiveDateIso);
    await prefs.setStringList(_keyMasteredSigns, progress.masteredSignIds.toList());
    await prefs.setStringList(_keyCompletedLessons, progress.completedLessonIds.toList());
    await prefs.setInt(_keyCameraTests, progress.cameraTestsPassed);
  }

  static Future<void> resetAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}

