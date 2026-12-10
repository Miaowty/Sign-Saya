import 'package:flutter/material.dart';

import '../data/lessons_data.dart';
import '../data/repositories/progress_repository.dart';
import '../data/signs_dataset.dart';
import '../domain/achievements.dart' as achievements;
import '../domain/domain.dart';
import '../domain/xp_rules.dart' as xp_rules;
import '../models/user_progress.dart';

/// Domain-backed progress holder.
///
/// [ProgressState] is the source of truth; the legacy [UserProgress] view
/// and the pre-domain getters are derived from it so existing screens keep
/// working unchanged. All XP, heart, streak, unlocking, achievement and
/// Leitner SRS decisions delegate to `lib/domain/`.
class ProgressController extends ChangeNotifier {
  final ProgressRepository _repository;
  final DateTime Function() _clock;

  ProgressState _state;
  bool _isLoading = true;

  ProgressController({
    ProgressRepository? repository,
    DateTime Function()? clock,
  }) : _repository = repository ?? SharedPreferencesProgressRepository(),
       _clock = clock ?? DateTime.now,
       _state = ProgressState.initial(
         DateOnly.fromDateTime((clock ?? DateTime.now)()),
       );

  // ---------------------------------------------------------------------------
  // Legacy-compatible view (pre-domain getters, derived from _state).
  // ---------------------------------------------------------------------------

  /// Legacy model mapped faithfully from [_state]. Note the domain counts a
  /// fresh user as streak 0 until the first activity, where the legacy
  /// model defaulted to 1.
  UserProgress get progress => UserProgress(
    xp: _state.totalXp,
    streakDays: _state.streakDays,
    lastActiveDateIso: _state.today.toIso(),
    masteredSignIds: _state.masteredSignIds,
    completedLessonIds: _state.completedLessonIds,
    cameraTestsPassed: _state.cameraAttemptsPassed,
  );

  bool get isLoading => _isLoading;

  int get xp => _state.totalXp;
  int get streak => _state.streakDays;
  int get level => _state.level;
  double get levelProgress => (_state.totalXp % 100) / 100.0;
  Set<String> get masteredSigns => _state.masteredSignIds;
  Set<String> get completedLessons => _state.completedLessonIds;
  int get cameraTestsCount => _state.cameraAttemptsPassed;

  int get totalSignsCount => SignsDataset.allSigns.length;
  int get totalLessonsCount => LessonsData.modules.length;

  double get overallMasteryRate =>
      totalSignsCount > 0
          ? (_state.masteredSignIds.length / totalSignsCount)
          : 0.0;

  // ---------------------------------------------------------------------------
  // Domain-backed getters.
  // ---------------------------------------------------------------------------

  ProgressState get state => _state;

  int get hearts => currentHearts(_state, _clock());

  /// XP earned today. When the calendar has moved past the stored date the
  /// effective value is 0 (the stored value is only rolled over for real on
  /// the next activity, so the streak gap measurement stays correct).
  int get xpToday {
    if (_today.isAfter(_state.today)) return 0;
    return _state.xpToday;
  }

  double get dailyGoalProgress =>
      xp_rules.dailyGoalProgress(_state.copyWith(xpToday: xpToday));

  List<SrsItem> get dueReviewItems =>
      LeitnerScheduler.dueItems(_state.srsItems, _clock());

  Set<String> get unlockedAchievements =>
      achievements.unlockedAchievements(_state);

  bool get canPractice => canStartPractice(_state, _clock());

  DateOnly get _today => DateOnly.fromDateTime(_clock());

  // ---------------------------------------------------------------------------
  // Lifecycle.
  // ---------------------------------------------------------------------------

  Future<void> init() async {
    _isLoading = true;
    notifyListeners();

    // Pure read: no day rollover or streak advance on load. The stored date
    // is the streak anchor, so rolling over here would corrupt the gap
    // calculation; rollover happens on the next recorded activity instead.
    _state = await _repository.load(now: _clock());
    _isLoading = false;
    notifyListeners();
  }

  Future<void> reset() async {
    await _repository.clear();
    _state = ProgressState.initial(_today);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Mutations. Every mutation records activity (day rollover + streak),
  // persists through the repository, and notifies listeners.
  // ---------------------------------------------------------------------------

  Future<void> addXp(int amount) async {
    var next = _recordActivity(_state, _today);
    next = awardXp(next, amount);
    await _persist(next);
  }

  Future<void> markSignMastered(String signId) async {
    var next = _recordActivity(_state, _today);
    final alreadyLearned = next.masteredSignIds.contains(signId);
    next = next.copyWith(masteredSignIds: {...next.masteredSignIds, signId});
    next = awardXp(next, xpForFirstLearn(alreadyLearned: alreadyLearned));
    await _persist(next);
  }

  Future<void> markLessonCompleted(String lessonId, int xpReward) async {
    var next = _recordActivity(_state, _today);
    final alreadyCompleted = next.completedLessonIds.contains(lessonId);
    next = next.copyWith(
      completedLessonIds: {...next.completedLessonIds, lessonId},
    );
    // The legacy signature carries the module's XP reward rather than a
    // sign count, so the domain's per-sign lesson formula cannot be used
    // here; award the caller-provided reward, first completion only.
    if (!alreadyCompleted) {
      next = awardXp(next, xpReward);
    }
    await _persist(next);
  }

  Future<void> recordCameraTestPassed({String? signId}) async {
    var next = _recordActivity(_state, _today);
    next = next.copyWith(cameraAttemptsPassed: next.cameraAttemptsPassed + 1);
    next = awardXp(next, xpForCameraPass());
    if (signId != null) {
      final alreadyLearned = next.masteredSignIds.contains(signId);
      next = next.copyWith(masteredSignIds: {...next.masteredSignIds, signId});
      next = awardXp(next, xpForFirstLearn(alreadyLearned: alreadyLearned));
    }
    await _persist(next);
  }

  /// Records a spaced-repetition review for [signId].
  ///
  /// A pass earns the domain correct-answer XP (plus the first-learn bonus
  /// the first time the sign is mastered); a fail loses a heart. A shallow
  /// pass demotes the item like a fail but costs no heart and earns no XP.
  /// Reviewing a not-yet-tracked sign starts it from box 1 first.
  Future<void> recordReview(String signId, ReviewOutcome outcome) async {
    final now = _clock();
    var next = _recordActivity(_state, _today);
    final wasGraduated = next.srsItems[signId]?.graduated ?? false;

    next = _applySrsOutcome(next, signId, outcome, now);

    if (!wasGraduated) {
      switch (outcome) {
        case ReviewOutcome.pass:
          next = awardXp(next, xpForMcqAnswer(isCorrect: true));
          final alreadyLearned = next.masteredSignIds.contains(signId);
          if (!alreadyLearned) {
            next = next.copyWith(
              masteredSignIds: {...next.masteredSignIds, signId},
            );
            next = awardXp(next, xpForFirstLearn(alreadyLearned: false));
          }
        case ReviewOutcome.fail:
          next = loseHeart(next, now);
        case ReviewOutcome.shallowPass:
          break;
      }
    }
    await _persist(next);
  }

  /// Records a camera sign-recognition attempt for [signId].
  ///
  /// The [passed] flag drives the passed/failed counters (a shallow pass
  /// still counts as passed); [isShallowPass] demotes the SRS item like a
  /// fail and earns only the effort XP, with no heart loss. A failed
  /// attempt loses a heart.
  Future<void> recordCameraAttempt({
    required String signId,
    required bool passed,
    bool isShallowPass = false,
  }) async {
    final now = _clock();
    var next = _recordActivity(_state, _today);

    final outcome =
        !passed
            ? ReviewOutcome.fail
            : isShallowPass
            ? ReviewOutcome.shallowPass
            : ReviewOutcome.pass;
    next = _applySrsOutcome(next, signId, outcome, now);

    next = next.copyWith(
      cameraAttemptsPassed: next.cameraAttemptsPassed + (passed ? 1 : 0),
      cameraAttemptsFailed: next.cameraAttemptsFailed + (passed ? 0 : 1),
    );

    switch (outcome) {
      case ReviewOutcome.pass:
        next = awardXp(next, xpForCameraPass());
        final alreadyLearned = next.masteredSignIds.contains(signId);
        if (!alreadyLearned) {
          next = next.copyWith(
            masteredSignIds: {...next.masteredSignIds, signId},
          );
          next = awardXp(next, xpForFirstLearn(alreadyLearned: false));
        }
      case ReviewOutcome.shallowPass:
        next = awardXp(next, xpForCameraFail());
      case ReviewOutcome.fail:
        next = awardXp(next, xpForCameraFail());
        next = loseHeart(next, now);
    }
    await _persist(next);
  }

  Future<void> loseOneHeart() async {
    var next = _recordActivity(_state, _today);
    next = loseHeart(next, _clock());
    await _persist(next);
  }

  Future<void> markUnitCompleted(String unitId) async {
    var next = _recordActivity(_state, _today);
    final alreadyCompleted = next.completedUnitIds.contains(unitId);
    next = next.copyWith(completedUnitIds: {...next.completedUnitIds, unitId});
    next = awardXp(
      next,
      xpForUnitCompletion(alreadyCompleted: alreadyCompleted),
    );
    await _persist(next);
  }

  // ---------------------------------------------------------------------------
  // Internals.
  // ---------------------------------------------------------------------------

  /// Applies day rollover + streak for activity on [activityDate].
  ///
  /// Order matters: `xpToday` is reset first (without moving the date), then
  /// [updateStreak] measures the gap from the stored date and advances it,
  /// and finally [rollOverDayIfNeeded] covers any remaining date move.
  ProgressState _recordActivity(ProgressState state, DateOnly activityDate) {
    var next = state;
    if (activityDate.isAfter(next.today)) {
      next = next.copyWith(xpToday: 0);
    }
    next = updateStreak(next, activityDate);
    next = rollOverDayIfNeeded(next, activityDate);
    return next;
  }

  ProgressState _applySrsOutcome(
    ProgressState state,
    String signId,
    ReviewOutcome outcome,
    DateTime now,
  ) {
    final item = state.srsItems[signId] ?? SrsItem.start(signId, now);
    final scheduled = LeitnerScheduler.scheduleReview(item, outcome, now);
    final items = {...state.srsItems};
    // A null schedule means the item graduated out of the scheduler; keep
    // it recorded as graduated rather than dropping it.
    items[signId] = scheduled ?? item.copyWith(graduated: true);
    return state.copyWith(srsItems: items);
  }

  Future<void> _persist(ProgressState next) async {
    _state = next;
    await _repository.save(_state);
    notifyListeners();
  }
}
