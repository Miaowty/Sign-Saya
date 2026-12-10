import 'progress_state.dart';

/// Achievement earned by learning a first sign.
const String firstSignAchievementId = 'first_sign';

/// Achievement earned by learning 10 signs.
const String tenSignsAchievementId = 'ten_signs';

/// Achievement earned by reaching a 7-day streak.
const String sevenDayStreakAchievementId = 'seven_day_streak';

/// Achievement earned by completing a first unit.
const String firstUnitAchievementId = 'first_unit';

/// Achievement earned by passing 5 camera attempts.
const String cameraVisionHeroAchievementId = 'camera_vision_hero';

/// Achievement earned by reaching level 5.
const String level5AchievementId = 'level_5';

/// Every achievement id, in display order.
const List<String> allAchievementIds = [
  firstSignAchievementId,
  tenSignsAchievementId,
  sevenDayStreakAchievementId,
  firstUnitAchievementId,
  cameraVisionHeroAchievementId,
  level5AchievementId,
];

/// Whether the single achievement [achievementId] is unlocked by [state].
///
/// Unknown ids are never unlocked.
bool isAchievementUnlocked(String achievementId, ProgressState state) {
  switch (achievementId) {
    case firstSignAchievementId:
      return state.masteredSignIds.isNotEmpty;
    case tenSignsAchievementId:
      return state.masteredSignIds.length >= 10;
    case sevenDayStreakAchievementId:
      return state.streakDays >= 7;
    case firstUnitAchievementId:
      return state.completedUnitIds.isNotEmpty;
    case cameraVisionHeroAchievementId:
      return state.cameraAttemptsPassed >= 5;
    case level5AchievementId:
      return state.level >= 5;
    default:
      return false;
  }
}

/// All achievement ids unlocked by [state], derived purely from it.
Set<String> unlockedAchievementIds(ProgressState state) {
  return Set.unmodifiable(
    allAchievementIds.where((id) => isAchievementUnlocked(id, state)),
  );
}

/// Alias for [unlockedAchievementIds].
Set<String> unlockedAchievements(ProgressState state) {
  return unlockedAchievementIds(state);
}
