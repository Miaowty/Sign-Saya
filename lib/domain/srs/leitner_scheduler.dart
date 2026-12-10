import 'srs_item.dart';

/// Outcome of a single spaced-repetition review.
enum ReviewOutcome {
  /// Confident correct answer: advance one box.
  pass,

  /// Wrong answer: reset to box 1.
  fail,

  /// Correct but shaky / assisted answer: reset to box 1.
  ///
  /// A shallow pass is treated exactly like a [fail]; it never graduates
  /// an item, not even from box 5.
  shallowPass,
}

/// The five-box Leitner scheduler.
///
/// Intervals are keyed by the box an item moves *into*:
///
/// - Box 1: 10 minutes (same session) — also where failures land.
/// - Box 2: 1 day
/// - Box 3: 2 days
/// - Box 4: 4 days
/// - Box 5: 8 days
///
/// Passing box 5 graduates the item. [LeitnerScheduler.scheduleReview]
/// returns `null` to signal graduation.
class LeitnerScheduler {
  LeitnerScheduler._();

  static const int minBox = 1;
  static const int maxBox = 5;

  static const Duration box1Interval = Duration(minutes: 10);
  static const Duration box2Interval = Duration(days: 1);
  static const Duration box3Interval = Duration(days: 2);
  static const Duration box4Interval = Duration(days: 4);
  static const Duration box5Interval = Duration(days: 8);

  /// Review interval for [box] (1..5).
  ///
  /// Throws an [ArgumentError] for boxes outside that range.
  static Duration intervalForBox(int box) {
    switch (box) {
      case 1:
        return box1Interval;
      case 2:
        return box2Interval;
      case 3:
        return box3Interval;
      case 4:
        return box4Interval;
      case 5:
        return box5Interval;
      default:
        throw ArgumentError.value(box, 'box', 'Box must be between 1 and 5.');
    }
  }

  /// Applies [outcome] to [item] as reviewed at [now].
  ///
  /// - [ReviewOutcome.pass] advances one box and schedules the next review
  ///   after the new box's interval. Passing box 5 graduates the item and
  ///   returns `null`.
  /// - [ReviewOutcome.fail] and [ReviewOutcome.shallowPass] reset the item
  ///   to box 1, due again in 10 minutes.
  ///
  /// [item] itself is never mutated.
  static SrsItem? scheduleReview(
    SrsItem item,
    ReviewOutcome outcome,
    DateTime now,
  ) {
    if (item.graduated) {
      return null;
    }
    if (outcome == ReviewOutcome.pass) {
      if (item.box >= maxBox) {
        return null;
      }
      final nextBox = item.box + 1;
      return item.copyWith(
        box: nextBox,
        dueAt: now.add(intervalForBox(nextBox)),
        graduated: false,
      );
    }
    // fail and shallowPass share the same demotion.
    return item.copyWith(
      box: minBox,
      dueAt: now.add(box1Interval),
      graduated: false,
    );
  }

  /// Items from [items] that are due at [now], earliest [SrsItem.dueAt]
  /// first. Graduated items are never due.
  static List<SrsItem> dueItems(Map<String, SrsItem> items, DateTime now) {
    final due = items.values.where((item) => item.isDueAt(now)).toList();
    due.sort((a, b) => a.dueAt.compareTo(b.dueAt));
    return List.unmodifiable(due);
  }
}

/// Review interval for [box] (1..5). See [LeitnerScheduler.intervalForBox].
Duration intervalForBox(int box) => LeitnerScheduler.intervalForBox(box);

/// Applies [outcome] to [item]. See [LeitnerScheduler.scheduleReview].
SrsItem? scheduleReview(SrsItem item, ReviewOutcome outcome, DateTime now) {
  return LeitnerScheduler.scheduleReview(item, outcome, now);
}

/// Items due at [now], sorted by due time. See [LeitnerScheduler.dueItems].
List<SrsItem> dueItems(Map<String, SrsItem> items, DateTime now) {
  return LeitnerScheduler.dueItems(items, now);
}
