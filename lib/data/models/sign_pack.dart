import 'quiz_question.dart';
import 'sign_entry.dart';
import 'sign_language.dart';
import 'unit.dart';

/// Maturity of a sign pack's content.
enum PackStatus {
  /// Content is shipped (still subject to its entries' provenance).
  shipped,

  /// Prototype content; not verified for learners.
  experimental,
}

/// A complete, self-contained pack for one sign language.
class SignPack {
  const SignPack({
    required this.id,
    required this.language,
    required this.displayName,
    required this.status,
    required this.signs,
    required this.units,
    required this.quizQuestions,
  });

  /// Pack id, e.g. `asl` / `fsl`.
  final String id;

  /// Language this pack teaches.
  final SignLanguage language;

  /// Human-readable pack name.
  final String displayName;

  /// Maturity of this pack's content.
  final PackStatus status;

  /// All signs in the pack. Lesson and quiz sign ids resolve against this.
  final List<SignEntry> signs;

  /// Sequential units covering the pack's signs.
  final List<Unit> units;

  /// Quiz questions for the pack.
  final List<PackQuizQuestion> quizQuestions;
}
