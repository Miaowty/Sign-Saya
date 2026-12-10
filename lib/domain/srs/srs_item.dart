/// A single sign tracked by the Leitner spaced-repetition scheduler.
///
/// [box] ranges from 1 (new / recently failed) to 5 (about to graduate).
/// Passing box 5 graduates the item; see `leitner_scheduler.dart`.
class SrsItem {
  /// Identifier of the sign this item schedules reviews for.
  final String signId;

  /// Current Leitner box, between 1 and 5 inclusive.
  final int box;

  /// When this item is next due for review.
  final DateTime dueAt;

  /// Whether the item has graduated out of the scheduler.
  final bool graduated;

  SrsItem({
    required this.signId,
    required this.box,
    required this.dueAt,
    this.graduated = false,
  }) : assert(box >= 1 && box <= 5, 'box must be between 1 and 5'),
       assert(signId != '', 'signId must not be empty');

  /// A brand-new item in box 1 that is due immediately at [now].
  factory SrsItem.start(String signId, DateTime now) {
    return SrsItem(signId: signId, box: 1, dueAt: now);
  }

  /// Alias for [signId], matching how items are keyed in progress maps.
  String get id => signId;

  /// Whether this item is due at [now] (and has not graduated).
  bool isDueAt(DateTime now) => !graduated && !dueAt.isAfter(now);

  SrsItem copyWith({
    String? signId,
    int? box,
    DateTime? dueAt,
    bool? graduated,
  }) {
    return SrsItem(
      signId: signId ?? this.signId,
      box: box ?? this.box,
      dueAt: dueAt ?? this.dueAt,
      graduated: graduated ?? this.graduated,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is SrsItem &&
            signId == other.signId &&
            box == other.box &&
            dueAt == other.dueAt &&
            graduated == other.graduated;
  }

  @override
  int get hashCode => Object.hash(signId, box, dueAt, graduated);

  @override
  String toString() {
    return 'SrsItem(signId: $signId, box: $box, dueAt: $dueAt, '
        'graduated: $graduated)';
  }
}
