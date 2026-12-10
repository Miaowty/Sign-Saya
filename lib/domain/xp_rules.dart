import 'date_only.dart';
import 'progress_state.dart';

/// XP awarded the first time a sign is learned. Repeats award 0.
const int firstLearnSignXp = 10;

/// XP for a correct multiple-choice answer.
const int mcqCorrectXp = 5;

/// XP for a passing camera sign-recognition attempt.
const int cameraPassXp = 15;

/// XP for a failed camera sign-recognition attempt (effort still counts).
const int cameraFailXp = 2;

/// Flat XP component of a lesson-completion award.
const int lessonCompletionBaseXp = 20;

/// Additional lesson-completion XP per sign in the lesson.
const int lessonCompletionPerSignXp = 2;

/// Bonus XP for completing a unit the first time. Replays award 0.
const int unitCompletionBonusXp = 50;

/// Default daily XP goal.
const int defaultDailyGoalXp = 50;

/// XP for learning a sign: [firstLearnSignXp] the first time, 0 on repeat.
int xpForFirstLearn({required bool alreadyLearned}) {
  return alreadyLearned ? 0 : firstLearnSignXp;
}

/// XP for a multiple-choice answer: [mcqCorrectXp] if correct, else 0.
int xpForMcqAnswer({required bool isCorrect}) {
  return isCorrect ? mcqCorrectXp : 0;
}

/// XP for a passing camera attempt.
int xpForCameraPass() => cameraPassXp;

/// XP for a failed camera attempt.
int xpForCameraFail() => cameraFailXp;

/// XP for completing a lesson of [signCount] signs:
/// `20 + 2 * signCount`. Awarded once — pass `alreadyCompleted: true`
/// (the lesson is already in `ProgressState.completedLessonIds`) for 0.
int xpForLessonCompletion({
  required int signCount,
  required bool alreadyCompleted,
}) {
  if (signCount < 0) {
    throw ArgumentError.value(signCount, 'signCount', 'Must not be negative.');
  }
  if (alreadyCompleted) {
    return 0;
  }
  return lessonCompletionBaseXp + lessonCompletionPerSignXp * signCount;
}

/// XP bonus for completing a unit: [unitCompletionBonusXp] the first
/// time, 0 on replay.
int xpForUnitCompletion({required bool alreadyCompleted}) {
  return alreadyCompleted ? 0 : unitCompletionBonusXp;
}

/// Returns [state] with [amount] added to both lifetime and today's XP.
///
/// Non-positive amounts leave the state unchanged. Callers are responsible
/// for rolling the day over first (see [rollOverDayIfNeeded]) so XP lands
/// on the right date.
ProgressState awardXp(ProgressState state, int amount) {
  if (amount <= 0) {
    return state;
  }
  return state.copyWith(
    totalXp: state.totalXp + amount,
    xpToday: state.xpToday + amount,
  );
}

/// Whether [state] has reached [dailyGoalXp] XP today.
bool hasMetDailyGoal(
  ProgressState state, {
  int dailyGoalXp = defaultDailyGoalXp,
}) {
  return state.xpToday >= dailyGoalXp;
}

/// Alias for [hasMetDailyGoal].
bool isDailyGoalMet(
  ProgressState state, {
  int dailyGoalXp = defaultDailyGoalXp,
}) {
  return hasMetDailyGoal(state, dailyGoalXp: dailyGoalXp);
}

/// Fraction of the daily goal reached today, clamped to `0.0`..`1.0`.
double dailyGoalProgress(
  ProgressState state, {
  int dailyGoalXp = defaultDailyGoalXp,
}) {
  if (dailyGoalXp <= 0) {
    return 1;
  }
  return (state.xpToday / dailyGoalXp).clamp(0.0, 1.0).toDouble();
}

/// Rolls [state] over to [currentDate]: when the calendar has moved past
/// `state.today`, `xpToday` resets to 0 and `today` becomes [currentDate].
/// Lifetime XP is preserved.
///
/// Same-day and backwards dates leave the state unchanged, so a stray
/// early-morning or mis-clocked call can never erase today's progress.
ProgressState rollOverDayIfNeeded(ProgressState state, DateOnly currentDate) {
  if (!currentDate.isAfter(state.today)) {
    return state;
  }
  return state.copyWith(today: currentDate, xpToday: 0);
}

/// Alias for [rollOverDayIfNeeded].
ProgressState rollOverDay(ProgressState state, DateOnly currentDate) {
  return rollOverDayIfNeeded(state, currentDate);
}
