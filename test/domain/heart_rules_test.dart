import 'package:flutter_test/flutter_test.dart';
import 'package:sign_saya/domain/date_only.dart';
import 'package:sign_saya/domain/heart_rules.dart';
import 'package:sign_saya/domain/progress_state.dart';

void main() {
  final t0 = DateTime(2026, 3, 9, 10, 0);
  final today = DateOnly(2026, 3, 9);

  ProgressState stateWithHearts(int remaining, DateTime? lossAt) {
    return ProgressState.initial(
      today,
    ).copyWith(lastHeartLossAt: lossAt, heartsRemainingAtLastLoss: remaining);
  }

  group('currentHearts', () {
    test('a state that never lost a heart is full', () {
      expect(currentHearts(ProgressState.initial(today), t0), 5);
      expect(maxHearts, 5);
    });

    test('no refill before 30 minutes have elapsed', () {
      final state = stateWithHearts(2, t0);
      expect(currentHearts(state, t0.add(const Duration(minutes: 29))), 2);
    });

    test('refills one heart per 30 minutes', () {
      final state = stateWithHearts(1, t0);
      expect(currentHearts(state, t0.add(const Duration(minutes: 30))), 2);
      expect(currentHearts(state, t0.add(const Duration(minutes: 59))), 2);
      expect(currentHearts(state, t0.add(const Duration(minutes: 60))), 3);
      expect(currentHearts(state, t0.add(const Duration(minutes: 90))), 4);
    });

    test('refill is capped at 5 hearts', () {
      expect(
        currentHearts(
          stateWithHearts(4, t0),
          t0.add(const Duration(hours: 10)),
        ),
        5,
      );
      expect(
        currentHearts(
          stateWithHearts(0, t0),
          t0.add(const Duration(minutes: 150)),
        ),
        5,
      );
    });

    test('zero hearts stay zero until the first refill lands', () {
      final state = stateWithHearts(0, t0);
      expect(currentHearts(state, t0), 0);
      expect(currentHearts(state, t0.add(const Duration(minutes: 29))), 0);
      expect(currentHearts(state, t0.add(const Duration(minutes: 30))), 1);
    });

    test('a backwards clock refills nothing', () {
      final state = stateWithHearts(2, t0);
      expect(currentHearts(state, t0.subtract(const Duration(hours: 2))), 2);
    });
  });

  group('loseHeart', () {
    test('deducts one heart and anchors the refill clock at now', () {
      final state = loseHeart(ProgressState.initial(today), t0);
      expect(state.heartsRemainingAtLastLoss, 4);
      expect(state.lastHeartLossAt, t0);
      expect(currentHearts(state, t0.add(const Duration(minutes: 29))), 4);
      expect(currentHearts(state, t0.add(const Duration(minutes: 30))), 5);
    });

    test('credits due refills before deducting', () {
      // 1 heart left at t0; by t0+30 one has refilled, so losing one
      // lands back at 1 with the anchor moved to the loss time.
      final state = stateWithHearts(1, t0);
      final later = t0.add(const Duration(minutes: 30));
      final afterLoss = loseHeart(state, later);
      expect(afterLoss.heartsRemainingAtLastLoss, 1);
      expect(afterLoss.lastHeartLossAt, later);
      expect(
        currentHearts(afterLoss, later.add(const Duration(minutes: 29))),
        1,
      );
      expect(
        currentHearts(afterLoss, later.add(const Duration(minutes: 30))),
        2,
      );
    });

    test('losing at zero hearts is a no-op preserving the anchor', () {
      final state = stateWithHearts(0, t0);
      final attemptAt = t0.add(const Duration(minutes: 29));
      final result = loseHeart(state, attemptAt);
      // Anchor must not move, or the imminent refill would be delayed.
      expect(result.lastHeartLossAt, t0);
      expect(result.heartsRemainingAtLastLoss, 0);
      expect(currentHearts(result, t0.add(const Duration(minutes: 30))), 1);
    });

    test('repeated losses drain to zero and stop', () {
      var state = ProgressState.initial(today);
      for (var i = 0; i < 7; i++) {
        state = loseHeart(state, t0);
      }
      expect(state.heartsRemainingAtLastLoss, 0);
      expect(currentHearts(state, t0), 0);
    });
  });

  group('gating', () {
    test('practice requires at least one heart', () {
      expect(canStartPractice(stateWithHearts(0, t0), t0), isFalse);
      expect(canStartPractice(stateWithHearts(1, t0), t0), isTrue);
      expect(canStartPractice(ProgressState.initial(today), t0), isTrue);
    });

    test('practice unlocks again once a heart refills', () {
      final drained = stateWithHearts(0, t0);
      expect(
        canStartPractice(drained, t0.add(const Duration(minutes: 29))),
        isFalse,
      );
      expect(
        canStartPractice(drained, t0.add(const Duration(minutes: 30))),
        isTrue,
      );
    });

    test('review is never gated by hearts', () {
      expect(canStartReview(stateWithHearts(0, t0), t0), isTrue);
      expect(
        canStartReview(stateWithHearts(0, t0), t0.add(const Duration(days: 3))),
        isTrue,
      );
      expect(canStartReview(ProgressState.initial(today), t0), isTrue);
    });
  });
}
