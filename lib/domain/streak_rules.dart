import 'date_only.dart';
import 'progress_state.dart';

/// Returns [state] after activity on [activityDate], with the streak
/// updated by calendar-day gaps from `state.today` (the last active date):
///
/// - Same day: streak unchanged (a brand-new streak becomes 1).
/// - Next day (gap 1): `streakDays + 1`.
/// - Gap of exactly 2 days with a freeze held: one freeze is consumed and
///   the streak is kept.
/// - Any larger gap, or a 2-day gap with no freeze: streak resets to 1.
///
/// [activityDate] before `state.today` changes nothing. Reading a
/// [ProgressState] never advances its date — only this function returns a
/// state whose `today` has moved, and the original is left untouched.
ProgressState updateStreak(ProgressState state, DateOnly activityDate) {
  final gap = state.today.daysBetween(activityDate);

  if (gap < 0) {
    return state;
  }
  if (gap == 0) {
    if (state.streakDays == 0) {
      return state.copyWith(streakDays: 1);
    }
    return state;
  }
  if (state.streakDays == 0) {
    return state.copyWith(today: activityDate, streakDays: 1);
  }
  if (gap == 1) {
    return state.copyWith(
      today: activityDate,
      streakDays: state.streakDays + 1,
    );
  }
  if (gap == 2 && state.freezesHeld > 0) {
    return state.copyWith(
      today: activityDate,
      freezesHeld: state.freezesHeld - 1,
    );
  }
  return state.copyWith(today: activityDate, streakDays: 1);
}

/// Alias for [updateStreak].
ProgressState recordActivity(ProgressState state, DateOnly activityDate) {
  return updateStreak(state, activityDate);
}
