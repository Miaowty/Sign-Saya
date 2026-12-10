/// Finger groups used for per-finger scoring and feedback.
///
/// This mirrors an enum (`thumb`, `index`, `middle`, `ring`, `pinky`).
/// A real Dart `enum` cannot declare a value named `index`: enum values
/// are static members and `Enum.index` is an instance member, so the
/// compiler rejects `enum FingerGroup { thumb, index, ... }` with
/// "Can't declare a member that conflicts with an inherited one."
/// This class therefore exposes the same API surface as far as Dart
/// allows — the `FingerGroup.index` constant, [values], [name] and
/// [toString] — so callers can use it like the intended enum. The
/// `Enum.index` ordinal getter cannot coexist with a static member of
/// the same name in any Dart class, so it is omitted; [values] order
/// gives the ordinal (`values.indexOf(group)`).
final class FingerGroup {
  final String _name;

  const FingerGroup._(this._name);

  static const FingerGroup thumb = FingerGroup._('thumb');
  static const FingerGroup index = FingerGroup._('index');
  static const FingerGroup middle = FingerGroup._('middle');
  static const FingerGroup ring = FingerGroup._('ring');
  static const FingerGroup pinky = FingerGroup._('pinky');

  static const List<FingerGroup> values = <FingerGroup>[
    thumb,
    index,
    middle,
    ring,
    pinky,
  ];

  /// Mirrors `Enum.name`.
  String get name => _name;

  // No ==/hashCode override: instances are canonical consts created only
  // above, so identity equality is correct and allows const-map keys.

  @override
  String toString() => 'FingerGroup.$_name';
}

class MatchResult {
  final double score;
  final bool passed;
  final bool isShallowPass;
  final Map<FingerGroup, double> perFingerScores;
  final List<String> feedbackHints;

  const MatchResult({
    required this.score,
    required this.passed,
    required this.isShallowPass,
    required this.perFingerScores,
    required this.feedbackHints,
  });

  @override
  String toString() {
    return 'MatchResult(score: $score, passed: $passed, '
        'isShallowPass: $isShallowPass, '
        'perFingerScores: $perFingerScores, '
        'feedbackHints: $feedbackHints)';
  }
}
