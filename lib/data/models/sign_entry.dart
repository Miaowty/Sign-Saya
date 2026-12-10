import 'provenance.dart';
import 'sign_language.dart';

/// Coarse category of a sign.
enum SignCategory { alphabet, numbers, greetings, phrases, emotions, needs }

/// One sign in a sign-language pack.
///
/// [id] is language-scoped as `{language.prefix}_{slug}` so ids stay
/// unique across packs (e.g. `asl_sign_a`, `fsl_hello`).
class SignEntry {
  const SignEntry({
    required this.id,
    required this.language,
    required this.gloss,
    required this.symbol,
    required this.category,
    required this.description,
    required this.fingerSteps,
    required this.palmOrientation,
    required this.tips,
    required this.funFact,
    required this.difficulty,
    this.motion,
    required this.cameraVerifiable,
    required this.provenance,
  });

  /// Language-scoped id, e.g. `asl_sign_a`.
  final String id;

  /// Language this sign belongs to.
  final SignLanguage language;

  /// Gloss label for the sign, e.g. `Letter A` / `Thank You`.
  final String gloss;

  /// Short badge/symbol, e.g. `A`, `0`, or an emoji.
  final String symbol;

  /// Category of the sign.
  final SignCategory category;

  /// What the sign means / how it is formed, in prose.
  final String description;

  /// Step-by-step finger/hand instructions.
  final List<String> fingerSteps;

  /// Palm orientation while signing.
  final String palmOrientation;

  /// Memorization / execution tips.
  final String tips;

  /// Engaging side note about the sign.
  final String funFact;

  /// Difficulty on a 1–3 scale (1 beginner, 2 intermediate, 3 advanced).
  final int difficulty;

  /// Required movement/trajectory, or null for a static hold.
  final String? motion;

  /// Whether a camera check can verify this sign (static single-hand
  /// holds only; false for movement or two-handed signs).
  final bool cameraVerifiable;

  /// Provenance of this entry's content.
  final Provenance provenance;
}
