import 'lesson.dart';
import 'sign_language.dart';

/// A sequential unit of lessons within a sign pack.
///
/// Units form a chain via [prerequisiteUnitId]: the first unit (lowest
/// [order]) has a null prerequisite and each later unit points at the
/// previous unit's id.
class Unit {
  const Unit({
    required this.id,
    required this.language,
    required this.title,
    required this.subtitle,
    required this.order,
    this.prerequisiteUnitId,
    required this.lessons,
    this.checkpointLessonId,
    required this.themeToken,
  });

  /// Unit id, unique within its pack.
  final String id;

  /// Language this unit teaches.
  final SignLanguage language;

  /// Human-readable unit title.
  final String title;

  /// Short subtitle describing the unit's contents.
  final String subtitle;

  /// 1-based position of the unit in its pack's sequence.
  final int order;

  /// Id of the unit that must come before this one, or null for the first.
  final String? prerequisiteUnitId;

  /// Lessons in this unit, in order.
  final List<Lesson> lessons;

  /// Id of the checkpoint lesson in [lessons], if any.
  final String? checkpointLessonId;

  /// Flutter-free theme token (e.g. `teal`) mapped to colors by the UI.
  final String themeToken;
}
