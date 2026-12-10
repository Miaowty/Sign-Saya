import 'progress_state.dart';

/// Maximum hearts a user can hold.
const int maxHearts = 5;

/// Time to refill one heart.
const Duration heartRefillInterval = Duration(minutes: 30);

/// Hearts available at [now], derived purely from the state's last loss.
///
/// One heart refills every [heartRefillInterval] elapsed since
/// `lastHeartLossAt`, capped at [maxHearts]. A state that has never lost a
/// heart is full. A clock set backwards refills nothing.
int currentHearts(ProgressState state, DateTime now) {
  final remaining = state.heartsRemainingAtLastLoss.clamp(0, maxHearts);
  final lossAt = state.lastHeartLossAt;
  if (lossAt == null) {
    return maxHearts;
  }
  final elapsed = now.difference(lossAt);
  if (elapsed.isNegative) {
    return remaining;
  }
  final refilled = elapsed.inMinutes ~/ heartRefillInterval.inMinutes;
  final hearts = remaining + refilled;
  return hearts > maxHearts ? maxHearts : hearts;
}

/// Returns [state] with one heart lost at [now].
///
/// Refills that have come due by [now] are credited first, then one heart
/// is deducted and [now] becomes the new refill anchor. Losing a heart at
/// zero hearts is a no-op that preserves the existing anchor, so partial
/// progress toward the next refill is never thrown away.
ProgressState loseHeart(ProgressState state, DateTime now) {
  final current = currentHearts(state, now);
  if (current <= 0) {
    return state;
  }
  return state.copyWith(
    lastHeartLossAt: now,
    heartsRemainingAtLastLoss: current - 1,
  );
}

/// Whether practice (new lessons / camera attempts) may start: it needs
/// at least one heart.
bool canStartPractice(ProgressState state, DateTime now) {
  return currentHearts(state, now) >= 1;
}

/// Whether review may start. Review is never gated by hearts — SRS review
/// stays available at zero hearts so mistakes can still be repaired.
bool canStartReview(ProgressState state, DateTime now) => true;
