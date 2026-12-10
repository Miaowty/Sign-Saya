import 'sign_language.dart';

/// What a pack quiz question asks the learner to do.
enum PackQuestionType {
  /// Given a description, choose the sign it describes.
  descriptionToSign,

  /// Given a sign/gloss, choose the correct description.
  signToDescription,

  /// Identify the sign from a handshape/finger clue.
  handshapeClue,
}

/// One quiz question tied to a specific sign in a pack.
class PackQuizQuestion {
  const PackQuizQuestion({
    required this.id,
    required this.language,
    required this.unitId,
    required this.signId,
    required this.prompt,
    required this.options,
    required this.correctIndex,
    required this.explanation,
    required this.type,
    required this.difficulty,
  });

  /// Question id, unique within its pack.
  final String id;

  /// Language of the pack this question belongs to.
  final SignLanguage language;

  /// Id of the unit this question belongs to.
  final String unitId;

  /// Id of the sign being quizzed; must resolve inside the same pack.
  final String signId;

  /// Question text shown to the learner.
  final String prompt;

  /// Answer options.
  final List<String> options;

  /// Index of the correct entry in [options].
  final int correctIndex;

  /// Why the correct answer is correct.
  final String explanation;

  /// Question kind.
  final PackQuestionType type;

  /// Difficulty on a 1–3 scale (1 beginner, 2 intermediate, 3 advanced).
  final int difficulty;
}
