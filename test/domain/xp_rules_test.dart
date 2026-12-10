import 'package:flutter_test/flutter_test.dart';
import 'package:sign_saya/domain/date_only.dart';
import 'package:sign_saya/domain/progress_state.dart';
import 'package:sign_saya/domain/xp_rules.dart';

void main() {
  final day1 = DateOnly(2026, 3, 9);
  final day2 = DateOnly(2026, 3, 10);

  group('award amounts', () {
    test('first learn of a sign is 10 XP, repeats are 0', () {
      expect(xpForFirstLearn(alreadyLearned: false), 10);
      expect(xpForFirstLearn(alreadyLearned: true), 0);
    });

    test('MCQ correct is 5 XP, incorrect is 0', () {
      expect(xpForMcqAnswer(isCorrect: true), 5);
      expect(xpForMcqAnswer(isCorrect: false), 0);
    });

    test('camera pass is 15 XP and camera fail is 2 XP', () {
      expect(xpForCameraPass(), 15);
      expect(xpForCameraFail(), 2);
    });

    test('lesson completion is 20 + 2 per sign', () {
      expect(xpForLessonCompletion(signCount: 0, alreadyCompleted: false), 20);
      expect(xpForLessonCompletion(signCount: 5, alreadyCompleted: false), 30);
      expect(xpForLessonCompletion(signCount: 15, alreadyCompleted: false), 50);
    });

    test('lesson replay awards 0 (no double XP)', () {
      final state = ProgressState.initial(
        day1,
      ).copyWith(completedLessonIds: {'lesson-1'});
      final xp = xpForLessonCompletion(
        signCount: 5,
        alreadyCompleted: state.completedLessonIds.contains('lesson-1'),
      );
      expect(xp, 0);
    });

    test('negative sign counts are rejected', () {
      expect(
        () => xpForLessonCompletion(signCount: -1, alreadyCompleted: false),
        throwsArgumentError,
      );
    });

    test('unit completion bonus is 50 XP once, 0 on replay', () {
      expect(xpForUnitCompletion(alreadyCompleted: false), 50);
      expect(xpForUnitCompletion(alreadyCompleted: true), 0);
      expect(unitCompletionBonusXp, 50);
    });
  });

  group('awardXp', () {
    test('adds to both lifetime and today XP', () {
      final state = ProgressState.initial(day1);
      final updated = awardXp(state, 15);
      expect(updated.totalXp, 15);
      expect(updated.xpToday, 15);
      // Original state is untouched (immutable).
      expect(state.totalXp, 0);
      expect(state.xpToday, 0);
    });

    test('zero or negative amounts leave the state unchanged', () {
      final state = ProgressState.initial(day1).copyWith(totalXp: 40);
      expect(awardXp(state, 0).totalXp, 40);
      expect(awardXp(state, -5).totalXp, 40);
    });

    test('crossing 100 lifetime XP raises the level', () {
      final state = ProgressState.initial(day1).copyWith(totalXp: 90);
      expect(state.level, 1);
      expect(awardXp(state, 10).level, 2);
    });
  });

  group('daily goal', () {
    test('defaults to 50 XP per day', () {
      expect(defaultDailyGoalXp, 50);
      final state = ProgressState.initial(day1);
      expect(hasMetDailyGoal(state.copyWith(xpToday: 49)), isFalse);
      expect(hasMetDailyGoal(state.copyWith(xpToday: 50)), isTrue);
      expect(hasMetDailyGoal(state.copyWith(xpToday: 80)), isTrue);
    });

    test('supports a custom goal', () {
      final state = ProgressState.initial(day1).copyWith(xpToday: 20);
      expect(hasMetDailyGoal(state, dailyGoalXp: 20), isTrue);
      expect(hasMetDailyGoal(state, dailyGoalXp: 21), isFalse);
    });

    test('progress is the clamped fraction of the goal', () {
      final state = ProgressState.initial(day1).copyWith(xpToday: 25);
      expect(dailyGoalProgress(state), 0.5);
      expect(dailyGoalProgress(state.copyWith(xpToday: 500)), 1.0);
    });
  });

  group('rollOverDayIfNeeded', () {
    test('same day keeps xpToday and today', () {
      final state = ProgressState.initial(day1).copyWith(xpToday: 30);
      final rolled = rollOverDayIfNeeded(state, day1);
      expect(rolled.xpToday, 30);
      expect(rolled.today, day1);
    });

    test('next day resets xpToday but keeps lifetime XP', () {
      final state = ProgressState.initial(
        day1,
      ).copyWith(totalXp: 230, xpToday: 30);
      final rolled = rollOverDayIfNeeded(state, day2);
      expect(rolled.today, day2);
      expect(rolled.xpToday, 0);
      expect(rolled.totalXp, 230);
    });

    test('skipped days still reset exactly once', () {
      final state = ProgressState.initial(day1).copyWith(xpToday: 50);
      final rolled = rollOverDayIfNeeded(state, DateOnly(2026, 3, 20));
      expect(rolled.today, DateOnly(2026, 3, 20));
      expect(rolled.xpToday, 0);
    });

    test('a date in the past never erases today', () {
      final state = ProgressState.initial(day2).copyWith(xpToday: 30);
      final rolled = rollOverDayIfNeeded(state, day1);
      expect(rolled.xpToday, 30);
      expect(rolled.today, day2);
    });
  });

  group('ProgressState.initial', () {
    test('starts empty at level 1 with full hearts', () {
      final state = ProgressState.initial(day1);
      expect(state.totalXp, 0);
      expect(state.xpToday, 0);
      expect(state.today, day1);
      expect(state.streakDays, 0);
      expect(state.freezesHeld, 0);
      expect(state.lastFreezeGrantDate, isNull);
      expect(state.masteredSignIds, isEmpty);
      expect(state.completedLessonIds, isEmpty);
      expect(state.completedUnitIds, isEmpty);
      expect(state.cameraAttemptsPassed, 0);
      expect(state.cameraAttemptsFailed, 0);
      expect(state.lastHeartLossAt, isNull);
      expect(state.heartsRemainingAtLastLoss, 5);
      expect(state.srsItems, isEmpty);
      expect(state.level, 1);
    });

    test('level is (totalXp ~/ 100) + 1', () {
      expect(ProgressState.initial(day1).copyWith(totalXp: 99).level, 1);
      expect(ProgressState.initial(day1).copyWith(totalXp: 100).level, 2);
      expect(ProgressState.initial(day1).copyWith(totalXp: 250).level, 3);
    });
  });
}
