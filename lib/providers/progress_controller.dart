import 'package:flutter/material.dart';
import '../models/user_progress.dart';
import '../services/storage_service.dart';
import '../data/signs_dataset.dart';
import '../data/lessons_data.dart';

class ProgressController extends ChangeNotifier {
  UserProgress _progress = const UserProgress();
  bool _isLoading = true;

  UserProgress get progress => _progress;
  bool get isLoading => _isLoading;

  int get xp => _progress.xp;
  int get streak => _progress.streakDays;
  int get level => _progress.level;
  double get levelProgress => _progress.levelProgress;
  Set<String> get masteredSigns => _progress.masteredSignIds;
  Set<String> get completedLessons => _progress.completedLessonIds;
  int get cameraTestsCount => _progress.cameraTestsPassed;

  int get totalSignsCount => SignsDataset.allSigns.length;
  int get totalLessonsCount => LessonsData.modules.length;

  double get overallMasteryRate =>
      totalSignsCount > 0 ? (_progress.masteredSignIds.length / totalSignsCount) : 0.0;

  Future<void> init() async {
    _isLoading = true;
    notifyListeners();

    _progress = await StorageService.loadProgress();
    _isLoading = false;
    notifyListeners();
  }

  Future<void> addXp(int amount) async {
    _progress = _progress.copyWith(xp: _progress.xp + amount);
    await StorageService.saveProgress(_progress);
    notifyListeners();
  }

  Future<void> markSignMastered(String signId) async {
    final updated = Set<String>.from(_progress.masteredSignIds)..add(signId);
    _progress = _progress.copyWith(
      masteredSignIds: updated,
      xp: _progress.xp + 15,
    );
    await StorageService.saveProgress(_progress);
    notifyListeners();
  }

  Future<void> markLessonCompleted(String lessonId, int xpReward) async {
    final updated = Set<String>.from(_progress.completedLessonIds)..add(lessonId);
    _progress = _progress.copyWith(
      completedLessonIds: updated,
      xp: _progress.xp + xpReward,
    );
    await StorageService.saveProgress(_progress);
    notifyListeners();
  }

  Future<void> recordCameraTestPassed({String? signId}) async {
    final updatedMastered = Set<String>.from(_progress.masteredSignIds);
    if (signId != null) {
      updatedMastered.add(signId);
    }

    _progress = _progress.copyWith(
      cameraTestsPassed: _progress.cameraTestsPassed + 1,
      masteredSignIds: updatedMastered,
      xp: _progress.xp + 25,
    );
    await StorageService.saveProgress(_progress);
    notifyListeners();
  }

  Future<void> reset() async {
    await StorageService.resetAll();
    _progress = const UserProgress();
    notifyListeners();
  }
}

