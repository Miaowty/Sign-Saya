import 'package:flutter_test/flutter_test.dart';
import 'package:sign_saya/domain/achievements.dart';
import 'package:sign_saya/domain/date_only.dart';
import 'package:sign_saya/domain/progress_state.dart';

void main() {
  final today = DateOnly(2026, 3, 9);

  ProgressState state({
    Set<String> mastered = const {},
    Set<String> completedUnits = const {},
    int streak = 0,
    int cameraPassed = 0,
    int cameraFailed = 0,
    int totalXp = 0,
  }) {
    return ProgressState.initial(today).copyWith(
      masteredSignIds: mastered,
      completedUnitIds: completedUnits,
      streakDays: streak,
      cameraAttemptsPassed: cameraPassed,
      cameraAttemptsFailed: cameraFailed,
      totalXp: totalXp,
    );
  }

  Set<String> tenSigns() => {for (var i = 0; i < 10; i++) 'sign-$i'};

  test('a fresh user has no achievements', () {
    expect(unlockedAchievementIds(state()), isEmpty);
  });

  test('achievement ids are the documented strings', () {
    expect(allAchievementIds, [
      'first_sign',
      'ten_signs',
      'seven_day_streak',
      'first_unit',
      'camera_vision_hero',
      'level_5',
    ]);
  });

  group('sign achievements', () {
    test('first sign unlocks at one mastered sign, not ten', () {
      final unlocked = unlockedAchievementIds(state(mastered: {'A'}));
      expect(unlocked, contains(firstSignAchievementId));
      expect(unlocked, isNot(contains(tenSignsAchievementId)));
    });

    test('ten signs unlocks at exactly ten mastered signs', () {
      final nine = {for (var i = 0; i < 9; i++) 'sign-$i'};
      expect(
        unlockedAchievementIds(state(mastered: nine)),
        isNot(contains(tenSignsAchievementId)),
      );
      final unlocked = unlockedAchievementIds(state(mastered: tenSigns()));
      expect(
        unlocked,
        containsAll([firstSignAchievementId, tenSignsAchievementId]),
      );
    });
  });

  group('streak, unit, camera, and level achievements', () {
    test('seven-day streak unlocks at a streak of 7', () {
      expect(
        unlockedAchievementIds(state(streak: 6)),
        isNot(contains(sevenDayStreakAchievementId)),
      );
      expect(
        unlockedAchievementIds(state(streak: 7)),
        contains(sevenDayStreakAchievementId),
      );
    });

    test('first unit unlocks on the first completed unit', () {
      expect(
        unlockedAchievementIds(state(completedUnits: {'unit-1'})),
        contains(firstUnitAchievementId),
      );
    });

    test('camera vision hero needs five camera passes; fails do not count', () {
      expect(
        unlockedAchievementIds(state(cameraPassed: 4, cameraFailed: 10)),
        isNot(contains(cameraVisionHeroAchievementId)),
      );
      expect(
        unlockedAchievementIds(state(cameraPassed: 5)),
        contains(cameraVisionHeroAchievementId),
      );
    });

    test('level 5 unlocks at 400 XP (level boundaries)', () {
      expect(
        unlockedAchievementIds(state(totalXp: 399)),
        isNot(contains(level5AchievementId)),
      );
      expect(
        unlockedAchievementIds(state(totalXp: 400)),
        contains(level5AchievementId),
      );
    });
  });

  test('multiple achievements unlock together from one state', () {
    final rich = state(
      mastered: tenSigns(),
      completedUnits: {'unit-1'},
      streak: 12,
      cameraPassed: 8,
      totalXp: 550,
    );
    expect(unlockedAchievementIds(rich), containsAll(allAchievementIds));
    expect(unlockedAchievements(rich), hasLength(6));
  });

  test('unknown achievement ids are never unlocked', () {
    expect(isAchievementUnlocked('nope', state()), isFalse);
    expect(
      isAchievementUnlocked(firstSignAchievementId, state(mastered: {'A'})),
      isTrue,
    );
    expect(isAchievementUnlocked(firstSignAchievementId, state()), isFalse);
  });
}
