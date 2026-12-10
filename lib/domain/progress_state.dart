import 'date_only.dart';
import 'srs/srs_item.dart';

const Object _unset = Object();

/// Immutable snapshot of everything the learning rules need about a user.
///
/// Rule modules (`xp_rules`, `heart_rules`, `streak_rules`, ...) read this
/// state and return a new one; nothing here mutates in place. Set and map
/// fields are defensively copied into unmodifiable collections.
class ProgressState {
  /// Lifetime XP earned.
  final int totalXp;

  /// XP earned on [today]. Reset by the day-rollover rule when the
  /// calendar moves on.
  final int xpToday;

  /// The date [xpToday] belongs to; also the last-active date the streak
  /// rule measures gaps from.
  final DateOnly today;

  /// Consecutive active days. Zero until the first activity is recorded.
  final int streakDays;

  /// Streak freezes currently held. A freeze covers a single missed day.
  final int freezesHeld;

  /// Date the most recent freeze was granted, if any.
  final DateOnly? lastFreezeGrantDate;

  /// Signs the user has learned at least once.
  final Set<String> masteredSignIds;

  /// Lessons completed at least once.
  final Set<String> completedLessonIds;

  /// Units completed at least once.
  final Set<String> completedUnitIds;

  /// Camera sign-recognition attempts that passed.
  final int cameraAttemptsPassed;

  /// Camera sign-recognition attempts that failed.
  final int cameraAttemptsFailed;

  /// When the last heart was lost, if ever. Hearts refill from this
  /// anchor; see `heart_rules.dart`.
  final DateTime? lastHeartLossAt;

  /// Hearts remaining immediately after that loss (5 before any loss).
  final int heartsRemainingAtLastLoss;

  /// Spaced-repetition items, keyed by sign id.
  final Map<String, SrsItem> srsItems;

  ProgressState({
    required this.today,
    this.totalXp = 0,
    this.xpToday = 0,
    this.streakDays = 0,
    this.freezesHeld = 0,
    this.lastFreezeGrantDate,
    Set<String> masteredSignIds = const {},
    Set<String> completedLessonIds = const {},
    Set<String> completedUnitIds = const {},
    this.cameraAttemptsPassed = 0,
    this.cameraAttemptsFailed = 0,
    this.lastHeartLossAt,
    this.heartsRemainingAtLastLoss = 5,
    Map<String, SrsItem> srsItems = const {},
  }) : masteredSignIds = Set.unmodifiable(masteredSignIds),
       completedLessonIds = Set.unmodifiable(completedLessonIds),
       completedUnitIds = Set.unmodifiable(completedUnitIds),
       srsItems = Map.unmodifiable(srsItems);

  /// A fresh state for a user whose first day is [today]: no XP, no streak
  /// yet, full hearts.
  factory ProgressState.initial(DateOnly today) {
    return ProgressState(today: today);
  }

  /// Current level: 100 XP per level, starting at level 1.
  int get level => (totalXp ~/ 100) + 1;

  /// Copies this state with the given fields replaced.
  ///
  /// Nullable fields ([lastFreezeGrantDate], [lastHeartLossAt]) can be
  /// explicitly cleared by passing `null`.
  ProgressState copyWith({
    int? totalXp,
    int? xpToday,
    DateOnly? today,
    int? streakDays,
    int? freezesHeld,
    Object? lastFreezeGrantDate = _unset,
    Set<String>? masteredSignIds,
    Set<String>? completedLessonIds,
    Set<String>? completedUnitIds,
    int? cameraAttemptsPassed,
    int? cameraAttemptsFailed,
    Object? lastHeartLossAt = _unset,
    int? heartsRemainingAtLastLoss,
    Map<String, SrsItem>? srsItems,
  }) {
    return ProgressState(
      totalXp: totalXp ?? this.totalXp,
      xpToday: xpToday ?? this.xpToday,
      today: today ?? this.today,
      streakDays: streakDays ?? this.streakDays,
      freezesHeld: freezesHeld ?? this.freezesHeld,
      lastFreezeGrantDate:
          identical(lastFreezeGrantDate, _unset)
              ? this.lastFreezeGrantDate
              : lastFreezeGrantDate as DateOnly?,
      masteredSignIds: masteredSignIds ?? this.masteredSignIds,
      completedLessonIds: completedLessonIds ?? this.completedLessonIds,
      completedUnitIds: completedUnitIds ?? this.completedUnitIds,
      cameraAttemptsPassed: cameraAttemptsPassed ?? this.cameraAttemptsPassed,
      cameraAttemptsFailed: cameraAttemptsFailed ?? this.cameraAttemptsFailed,
      lastHeartLossAt:
          identical(lastHeartLossAt, _unset)
              ? this.lastHeartLossAt
              : lastHeartLossAt as DateTime?,
      heartsRemainingAtLastLoss:
          heartsRemainingAtLastLoss ?? this.heartsRemainingAtLastLoss,
      srsItems: srsItems ?? this.srsItems,
    );
  }
}
