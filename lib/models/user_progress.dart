class UserProgress {
  final int xp;
  final int streakDays;
  final String lastActiveDateIso;
  final Set<String> masteredSignIds;
  final Set<String> completedLessonIds;
  final int cameraTestsPassed;

  const UserProgress({
    this.xp = 0,
    this.streakDays = 1,
    this.lastActiveDateIso = '',
    this.masteredSignIds = const {},
    this.completedLessonIds = const {},
    this.cameraTestsPassed = 0,
  });

  UserProgress copyWith({
    int? xp,
    int? streakDays,
    String? lastActiveDateIso,
    Set<String>? masteredSignIds,
    Set<String>? completedLessonIds,
    int? cameraTestsPassed,
  }) {
    return UserProgress(
      xp: xp ?? this.xp,
      streakDays: streakDays ?? this.streakDays,
      lastActiveDateIso: lastActiveDateIso ?? this.lastActiveDateIso,
      masteredSignIds: masteredSignIds ?? this.masteredSignIds,
      completedLessonIds: completedLessonIds ?? this.completedLessonIds,
      cameraTestsPassed: cameraTestsPassed ?? this.cameraTestsPassed,
    );
  }

  int get level => (xp ~/ 100) + 1;
  int get currentLevelXp => xp % 100;
  double get levelProgress => currentLevelXp / 100.0;
}

