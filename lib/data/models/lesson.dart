import 'sign_language.dart';

/// Kind of lesson activity.
enum LessonType { learn, practice, camera, review, checkpoint }

/// A single lesson inside a unit (defined in `unit.dart`).
class Lesson {
  const Lesson({
    required this.id,
    required this.language,
    required this.type,
    required this.title,
    required this.signIds,
    required this.xpReward,
    this.requiresCamera = false,
  });

  /// Lesson id, unique within its pack.
  final String id;

  /// Language this lesson teaches.
  final SignLanguage language;

  /// Activity kind.
  final LessonType type;

  /// Human-readable lesson title.
  final String title;

  /// Ids of signs covered; each must resolve inside the same pack.
  final List<String> signIds;

  /// XP awarded for completing the lesson.
  final int xpReward;

  /// Whether completing the lesson needs camera verification.
  final bool requiresCamera;
}
