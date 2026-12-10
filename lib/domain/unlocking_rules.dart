/// Whether unit [unitId] is unlocked: it is unlocked when it has no
/// prerequisite ([prerequisiteUnitId] is `null`) or when the prerequisite
/// unit is in [completedUnitIds].
bool isUnitUnlocked(
  String unitId,
  String? prerequisiteUnitId,
  Set<String> completedUnitIds,
) {
  if (prerequisiteUnitId == null) {
    return true;
  }
  return completedUnitIds.contains(prerequisiteUnitId);
}

/// Whether the lesson at [lessonIndex] in [lessonIds] is unlocked.
///
/// Index 0 is always unlocked; any later index requires the previous
/// lesson in [lessonIds] to be in [completedLessonIds]. Out-of-range
/// indices are never unlocked.
bool isLessonUnlocked(
  int lessonIndex,
  List<String> lessonIds,
  Set<String> completedLessonIds,
) {
  if (lessonIndex == 0) {
    return true;
  }
  if (lessonIndex < 0 || lessonIndex >= lessonIds.length) {
    return false;
  }
  return completedLessonIds.contains(lessonIds[lessonIndex - 1]);
}
