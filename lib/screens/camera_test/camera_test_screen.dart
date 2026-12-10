import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import '../../core/constants/app_colors.dart';
import '../../models/sign_item.dart';
import '../../data/signs_dataset.dart';
import '../../services/camera_service.dart';
import '../../services/gesture_tester_service.dart';
import '../../providers/progress_controller.dart';

class CameraTestScreen extends StatefulWidget {
  final SignItem? initialSign;
  final ProgressController progressController;

  const CameraTestScreen({
    super.key,
    this.initialSign,
    required this.progressController,
  });

  @override
  State<CameraTestScreen> createState() => _CameraTestScreenState();
}

class _CameraTestScreenState extends State<CameraTestScreen> {
  final CameraService _cameraService = CameraService();
  final GestureTesterService _gestureTester = GestureTesterService();

  late SignItem _selectedSign;
  bool _isCameraReady = false;
  VerificationResult _currentResult = const VerificationResult(
    state: VerificationState.idle,
    message: 'Press "Start Test" when ready',
  );

  @override
  void initState() {
    super.initState();
    _selectedSign = widget.initialSign ?? SignsDataset.allSigns.first;
    _initCamera();
  }

  Future<void> _initCamera() async {
    final success = await _cameraService.initialize();
    if (mounted) {
      setState(() {
        _isCameraReady = success;
      });
    }
  }

  @override
  void dispose() {
    _gestureTester.cancel();
    _cameraService.dispose();
    super.dispose();
  }

  void _startVerification() {
    _gestureTester.startVerification(
      targetSign: _selectedSign,
      onUpdate: (result) {
        if (mounted) {
          setState(() {
            _currentResult = result;
          });
        }
      },
      onComplete: (earnedXp) {
        widget.progressController.recordCameraTestPassed(signId: _selectedSign.id);
        _showSuccessDialog(earnedXp);
      },
    );
  }

  void _showSuccessDialog(int earnedXp) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: const BoxDecoration(
                color: AppColors.successContainer,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 48),
            ),
            const SizedBox(height: 16),
            const Text(
              'Sign Verified!',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'You successfully matched "${_selectedSign.title}" with ${_currentResult.accuracyPercent}% accuracy!',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.bolt_rounded, color: AppColors.accentDark, size: 20),
                  const SizedBox(width: 6),
                  Text(
                    '+$earnedXp XP Earned',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.accentDark,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _gestureTester.cancel();
                      setState(() {
                        _currentResult = const VerificationResult(
                          state: VerificationState.idle,
                          message: 'Press "Start Test" when ready',
                        );
                      });
                    },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: const Text('Practice Again'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _selectNextSign();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: const Text('Next Sign'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _selectNextSign() {
    final currentIndex = SignsDataset.allSigns.indexWhere((s) => s.id == _selectedSign.id);
    final nextIndex = (currentIndex + 1) % SignsDataset.allSigns.length;
    setState(() {
      _selectedSign = SignsDataset.allSigns[nextIndex];
      _currentResult = const VerificationResult(
        state: VerificationState.idle,
        message: 'Press "Start Test" when ready',
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            // 1. Camera Live Feed or Fallback Simulator
            Positioned.fill(
              child: _isCameraReady && _cameraService.controller != null
                  ? CameraPreview(_cameraService.controller!)
                  : _buildCameraSimulatorFallback(),
            ),

            // 2. Target Guide Box Overlay
            Positioned.fill(
              child: Center(
                child: Container(
                  width: 260,
                  height: 320,
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: _getGuideBoxColor(),
                      width: 3,
                    ),
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: Stack(
                    children: [
                      // Hand Silhouette Hint / Icon
                      Center(
                        child: Opacity(
                          opacity: 0.25,
                          child: Icon(
                            Icons.front_hand_rounded,
                            size: 140,
                            color: _getGuideBoxColor(),
                          ),
                        ),
                      ),
                      // Progress bar overlay if holding
                      if (_currentResult.state == VerificationState.holding)
                        Positioned(
                          bottom: 0,
                          left: 0,
                          right: 0,
                          child: ClipRRect(
                            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
                            child: LinearProgressIndicator(
                              value: _currentResult.progress,
                              minHeight: 8,
                              backgroundColor: Colors.transparent,
                              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.success),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),

            // 3. Top Floating App Bar & Target Sign Selector
            Positioned(
              top: 12,
              left: 16,
              right: 16,
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: IconButton(
                          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.videocam_rounded, color: AppColors.guideBorder, size: 18),
                            SizedBox(width: 6),
                            Text(
                              'Live Camera Testing',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: IconButton(
                          icon: const Icon(Icons.flip_camera_ios_rounded, color: Colors.white),
                          onPressed: () async {
                            await _cameraService.switchCamera();
                            setState(() {});
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Horizontal Quick Sign Selector
                  SizedBox(
                    height: 48,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: SignsDataset.allSigns.length,
                      itemBuilder: (ctx, index) {
                        final sign = SignsDataset.allSigns[index];
                        final isSelected = sign.id == _selectedSign.id;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: ChoiceChip(
                            label: Text(
                              sign.symbol,
                              style: TextStyle(
                                color: isSelected ? Colors.white : Colors.white70,
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                            selected: isSelected,
                            selectedColor: AppColors.primary,
                            backgroundColor: Colors.black45,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: BorderSide(
                                color: isSelected ? AppColors.primary : Colors.white24,
                              ),
                            ),
                            onSelected: (selected) {
                              if (selected) {
                                _gestureTester.cancel();
                                setState(() {
                                  _selectedSign = sign;
                                  _currentResult = const VerificationResult(
                                    state: VerificationState.idle,
                                    message: 'Press "Start Test" when ready',
                                  );
                                });
                              }
                            },
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),

            // 4. Bottom Controls & Feedback Panel
            Positioned(
              bottom: 16,
              left: 16,
              right: 16,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.3),
                      blurRadius: 20,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Target Sign summary
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: AppColors.primaryContainer,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Center(
                            child: Text(
                              _selectedSign.symbol,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                                color: AppColors.primaryDark,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Target: ${_selectedSign.title}',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                _currentResult.message,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: _getStatusColor(),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Feedback tip
                    if (_currentResult.feedbackTip.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.info_rounded, color: AppColors.primary, size: 16),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _currentResult.feedbackTip,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 16),

                    // Test Action Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _currentResult.state == VerificationState.holding
                            ? null
                            : _startVerification,
                        icon: Icon(
                          _currentResult.state == VerificationState.idle
                              ? Icons.play_arrow_rounded
                              : Icons.refresh_rounded,
                          size: 22,
                        ),
                        label: Text(
                          _currentResult.state == VerificationState.idle
                              ? 'Start Test'
                              : 'Retest Sign',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getGuideBoxColor() {
    switch (_currentResult.state) {
      case VerificationState.idle:
        return AppColors.guideBorder;
      case VerificationState.searchingHand:
        return Colors.amber;
      case VerificationState.analyzingPose:
        return AppColors.info;
      case VerificationState.holding:
        return AppColors.success;
      case VerificationState.success:
        return AppColors.success;
      case VerificationState.failed:
        return AppColors.error;
    }
  }

  Color _getStatusColor() {
    switch (_currentResult.state) {
      case VerificationState.idle:
        return AppColors.textSecondary;
      case VerificationState.searchingHand:
        return AppColors.accentDark;
      case VerificationState.analyzingPose:
        return AppColors.info;
      case VerificationState.holding:
      case VerificationState.success:
        return AppColors.success;
      case VerificationState.failed:
        return AppColors.error;
    }
  }

  Widget _buildCameraSimulatorFallback() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.camera_alt_outlined, color: Colors.white70, size: 54),
            ),
            const SizedBox(height: 16),
            const Text(
              'Camera Stream Active',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Simulating vision detection feed for testing',
              style: TextStyle(color: Colors.white54, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}

