import 'package:flutter_test/flutter_test.dart';
import 'package:sign_saya/domain/date_only.dart';
import 'package:sign_saya/domain/progress_state.dart';
import 'package:sign_saya/domain/streak_rules.dart';

void main() {
  ProgressState stateOn(DateOnly today, {int streak = 3, int freezes = 0}) {
    return ProgressState.initial(
      today,
    ).copyWith(streakDays: streak, freezesHeld: freezes);
  }

  group('same-day activity', () {
    test('leaves the streak unchanged', () {
      final day = DateOnly(2026, 3, 9);
      final updated = updateStreak(stateOn(day), day);
      expect(updated.streakDays, 3);
      expect(updated.today, day);
    });

    test('starts a brand-new streak at 1', () {
      final day = DateOnly(2026, 3, 9);
      final fresh = ProgressState.initial(day);
      expect(updateStreak(fresh, day).streakDays, 1);
    });
  });

  group('next-day activity', () {
    test('increments the streak by one', () {
      final updated = updateStreak(
        stateOn(DateOnly(2026, 3, 9)),
        DateOnly(2026, 3, 10),
      );
      expect(updated.streakDays, 4);
      expect(updated.today, DateOnly(2026, 3, 10));
    });

    test('increments across a month boundary', () {
      final updated = updateStreak(
        stateOn(DateOnly(2026, 1, 31)),
        DateOnly(2026, 2, 1),
      );
      expect(updated.streakDays, 4);
    });

    test('increments across a year boundary', () {
      final updated = updateStreak(
        stateOn(DateOnly(2025, 12, 31)),
        DateOnly(2026, 1, 1),
      );
      expect(updated.streakDays, 4);
    });

    test('increments across leap day', () {
      final updated = updateStreak(
        stateOn(DateOnly(2024, 2, 28)),
        DateOnly(2024, 2, 29),
      );
      expect(updated.streakDays, 4);
      final next = updateStreak(updated, DateOnly(2024, 3, 1));
      expect(next.streakDays, 5);
    });
  });

  group('missed days and freezes', () {
    test(
      'a 2-day gap with a freeze held consumes one freeze, keeps streak',
      () {
        final updated = updateStreak(
          stateOn(DateOnly(2026, 3, 9), freezes: 2),
          DateOnly(2026, 3, 11),
        );
        expect(updated.streakDays, 3);
        expect(updated.freezesHeld, 1);
        expect(updated.today, DateOnly(2026, 3, 11));
      },
    );

    test('a 2-day gap without a freeze resets the streak to 1', () {
      final updated = updateStreak(
        stateOn(DateOnly(2026, 3, 9)),
        DateOnly(2026, 3, 11),
      );
      expect(updated.streakDays, 1);
      expect(updated.freezesHeld, 0);
    });

    test('a gap wider than one missed day resets even with freezes held', () {
      final updated = updateStreak(
        stateOn(DateOnly(2026, 3, 9), freezes: 3),
        DateOnly(2026, 3, 13),
      );
      expect(updated.streakDays, 1);
      // The freeze is not consumed: it never covered this gap.
      expect(updated.freezesHeld, 3);
    });

    test('a long absence resets the streak to 1', () {
      final updated = updateStreak(
        stateOn(DateOnly(2026, 3, 9), streak: 30),
        DateOnly(2026, 4, 9),
      );
      expect(updated.streakDays, 1);
      expect(updated.today, DateOnly(2026, 4, 9));
    });

    test('freeze arithmetic crosses month boundaries', () {
      final updated = updateStreak(
        stateOn(DateOnly(2026, 1, 30), freezes: 1),
        DateOnly(2026, 2, 1),
      );
      expect(updated.streakDays, 3);
      expect(updated.freezesHeld, 0);
    });
  });

  group('immutability', () {
    test('an activity date in the past changes nothing', () {
      final state = stateOn(DateOnly(2026, 3, 10), freezes: 1);
      final updated = updateStreak(state, DateOnly(2026, 3, 9));
      expect(updated.streakDays, 3);
      expect(updated.today, DateOnly(2026, 3, 10));
      expect(updated.freezesHeld, 1);
    });

    test('the original state is never mutated by an update', () {
      final state = stateOn(DateOnly(2026, 3, 9), freezes: 1);
      updateStreak(state, DateOnly(2026, 3, 11));
      expect(state.streakDays, 3);
      expect(state.today, DateOnly(2026, 3, 9));
      expect(state.freezesHeld, 1);
    });
  });
}
