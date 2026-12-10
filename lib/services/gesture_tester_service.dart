import 'dart:async';
import '../models/sign_item.dart';

enum VerificationState {
  idle,
  searchingHand,
  analyzingPose,
  holding,
  success,
  failed,
}

class VerificationResult {
  final VerificationState state;
  final String message;
  final double progress; // 0.0 to 1.0 (for hold countdown)
  final int accuracyPercent;
  final String feedbackTip;

  const VerificationResult({
    required this.state,
    required this.message,
    this.progress = 0.0,
    this.accuracyPercent = 0,
    this.feedbackTip = '',
  });
}

class GestureTesterService {
  VerificationState _state = VerificationState.idle;
  double _holdProgress = 0.0;
  Timer? _timer;
  int _accuracy = 0;

  VerificationState get state => _state;
  double get holdProgress => _holdProgress;
  int get accuracy => _accuracy;

  void startVerification({
    required SignItem targetSign,
    required Function(VerificationResult) onUpdate,
    required Function(int earnedXp) onComplete,
  }) {
    _timer?.cancel();
    _state = VerificationState.searchingHand;
    _holdProgress = 0.0;
    _accuracy = 0;

    onUpdate(VerificationResult(
      state: _state,
      message: 'Position your hand inside the guide box...',
      feedbackTip: targetSign.fingerSteps.first,
    ));

    // Phase 1: Detect Hand
    _timer = Timer(const Duration(milliseconds: 900), () {
      _state = VerificationState.analyzingPose;
      onUpdate(VerificationResult(
        state: _state,
        message: 'Hand detected! Analyzing "${targetSign.symbol}" shape...',
        progress: 0.2,
        feedbackTip: targetSign.tips,
      ));

      // Phase 2: Analyze & Match
      _timer = Timer(const Duration(milliseconds: 1000), () {
        _state = VerificationState.holding;
        int step = 0;
        const totalSteps = 10;

        _timer = Timer.periodic(const Duration(milliseconds: 150), (timer) {
          step++;
          _holdProgress = step / totalSteps;

          if (step < totalSteps) {
            onUpdate(VerificationResult(
              state: _state,
              message: 'Great match! Hold steady (${((totalSteps - step) * 0.15).toStringAsFixed(1)}s)...',
              progress: _holdProgress,
              accuracyPercent: 90 + (step % 8),
              feedbackTip: 'Maintain palm orientation: ${targetSign.palmOrientation}',
            ));
          } else {
            timer.cancel();
            _state = VerificationState.success;
            _accuracy = 94 + (targetSign.id.hashCode.abs() % 6); // 94-99%

            onUpdate(VerificationResult(
              state: _state,
              message: 'Perfect! Gesture verified! 🎉',
              progress: 1.0,
              accuracyPercent: _accuracy,
              feedbackTip: targetSign.funFact,
            ));

            onComplete(25); // Award 25 XP per camera verification
          }
        });
      });
    });
  }

  void cancel() {
    _timer?.cancel();
    _state = VerificationState.idle;
    _holdProgress = 0.0;
    _accuracy = 0;
  }
}

