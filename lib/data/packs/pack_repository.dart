import '../models/quiz_question.dart';
import '../models/sign_entry.dart';
import '../models/sign_language.dart';
import '../models/sign_pack.dart';
import '../models/unit.dart';
import 'asl_pack.dart';
import 'fsl_pack.dart';

/// Indexes every [SignPack] so callers can look packs up by language and
/// resolve signs, units, and quiz questions by id without scanning packs
/// by hand. Pure Dart: no Flutter imports.
class PackRepository {
  const PackRepository(this.packs);

  /// Shared repository holding the ASL and FSL packs (same packs as the
  /// top-level [packRepository]).
  static const PackRepository instance = PackRepository([aslPack, fslPack]);

  /// All packs held by this repository.
  final List<SignPack> packs;

  /// All packs, as a getter alias for [packs].
  List<SignPack> get allPacks => packs;

  /// Packs keyed by language.
  Map<SignLanguage, SignPack> get byLanguage => {
    for (final pack in packs) pack.language: pack,
  };

  /// The pack for [language], or null if none is held.
  SignPack? packFor(SignLanguage language) => byLanguage[language];

  /// The sign with [id] in any pack, or null if it does not resolve.
  SignEntry? signById(String id) {
    for (final pack in packs) {
      for (final sign in pack.signs) {
        if (sign.id == id) return sign;
      }
    }
    return null;
  }

  /// The unit with [id] in any pack, or null if it does not resolve.
  Unit? unitById(String id) {
    for (final pack in packs) {
      for (final unit in pack.units) {
        if (unit.id == id) return unit;
      }
    }
    return null;
  }

  /// The quiz question with [id] in any pack, or null if it does not resolve.
  PackQuizQuestion? quizQuestionById(String id) {
    for (final pack in packs) {
      for (final question in pack.quizQuestions) {
        if (question.id == id) return question;
      }
    }
    return null;
  }

  /// Signs in the pack for [language] (empty if the language has no pack).
  List<SignEntry> signsForLanguage(SignLanguage language) =>
      packFor(language)?.signs ?? const [];

  /// Units in the pack for [language] (empty if the language has no pack).
  List<Unit> unitsForLanguage(SignLanguage language) =>
      packFor(language)?.units ?? const [];

  /// Quiz questions in the pack for [language] (empty if none).
  List<PackQuizQuestion> quizQuestionsForLanguage(SignLanguage language) =>
      packFor(language)?.quizQuestions ?? const [];

  /// Quiz questions belonging to the unit with [unitId] (empty if none).
  List<PackQuizQuestion> quizQuestionsForUnit(String unitId) => [
    for (final pack in packs)
      for (final question in pack.quizQuestions)
        if (question.unitId == unitId) question,
  ];
}

/// The app-wide repository holding the ASL and FSL packs.
final PackRepository packRepository = PackRepository([aslPack, fslPack]);
