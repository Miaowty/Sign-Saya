import 'dart:async';

import 'package:flutter/material.dart';
import 'package:camera/camera.dart';

import '../../core/constants/app_colors.dart';
import '../../models/sign_item.dart';
import '../../data/signs_dataset.dart';
import '../../services/camera_service.dart';
import '../../providers/progress_controller.dart';
import '../../data/models/reference_pose.dart';
import '../../data/models/sign_language.dart';
import '../../data/repositories/reference_pose_repository.dart';
import '../../ml/hand_tracker.dart';
import '../../ml/mediapipe/hand_landmark_painter.dart';
import '../../ml/mediapipe/platform_hand_tracker.dart';
import '../../ml/matching/asl_handshape_classifier.dart';
import '../../ml/matching/match_result.dart';
import '../../ml/matching/pose_matcher.dart';

class CameraTestScreen extends StatefulWidget {
  final SignItem? initialSign;
  final ProgressController progressController;
  final HandTracker? handTracker;
  final PoseMatcher? poseMatcher;
  final List<Landmark3D>? referencePose;
  final ReferencePoseRepository? poseRepository;
  final bool enableCameraPreview;

  const CameraTestScreen({
    super.key,
    this.initialSign,
    required this.progressController,
    this.handTracker,
    this.poseMatcher,
    this.referencePose,
    this.poseRepository,
    this.enableCameraPreview = true,
  });

  @override
  State<CameraTestScreen> createState() => _CameraTestScreenState();
}

class _CameraTestScreenState extends State<CameraTestScreen> {
  final CameraService _cameraService = CameraService();

  late SignItem _selectedSign;
  late HandTracker _handTracker;
  late PoseMatcher _poseMatcher;
  late ReferencePoseRepository _poseRepository;
  final AslHandshapeClassifier _handshapeClassifier =
      const AslHandshapeClassifier();

  bool _isCameraReady = false;
  bool _isTrackerStarting = false;
  bool _autoDetectMode = false;
  HandshapePrediction? _autoPrediction;
  SignItem? _detectedSign;
  String? _pendingPredictionId;
  int _pendingPredictionStreak = 0;
  MatchResult? _matchResult;
  List<List<Landmark2D>> _latestHandsLandmarks = const [];
  int _latestFrameWidth = 0;
  int _latestFrameHeight = 0;
  ReferencePose? _savedReferencePose;
  bool _isRecordingReference = false;
  final List<List<Landmark3D>> _calibrationFrames = [];
  static const int _calibrationTargetFrames = 15;
  bool _passedAwarded = false;
  bool _selfCheckAwarded = false;
  StreamSubscription<HandFrame>? _frameSubscription;

  List<Landmark3D>? get _activeReferencePose =>
      widget.referencePose ?? _savedReferencePose?.landmarks;

  bool get _isTrackerReady =>
      _handTracker.availability == HandTrackingAvailability.ready;

  bool get _hasBuiltInClassifier =>
      _handshapeClassifier.supportsSign(_selectedSign.id);

  bool get _isLiveMode =>
      _isTrackerReady &&
      (_activeReferencePose != null || _hasBuiltInClassifier);

  Widget? get _trackerPreview => buildPlatformTrackerPreview(_handTracker);

  @override
  void initState() {
    super.initState();
    _selectedSign = widget.initialSign ?? SignsDataset.allSigns.first;
    _autoDetectMode =
        widget.initialSign == null && widget.referencePose == null;
    _handTracker = widget.handTracker ?? createPlatformHandTracker();
    _poseMatcher = widget.poseMatcher ?? const PoseMatcher();
    _poseRepository =
        widget.poseRepository ?? SharedPreferencesReferencePoseRepository();
    // Only open CameraService when the tracker doesn't already own the webcam
    // (avoids double getUserMedia contention on browsers).
    if (widget.enableCameraPreview && _trackerPreview == null) {
      _initCamera();
    }
    if (_isTrackerReady) {
      _startTracking();
    }
    if (widget.referencePose == null) {
      _loadSavedPose(_selectedSign.id);
    }
  }

  Future<void> _loadSavedPose(String signId) async {
    try {
      final pose = await _poseRepository.loadPose(signId);
      if (mounted && _selectedSign.id == signId) {
        setState(() {
          _savedReferencePose = pose;
        });
      }
    } catch (_) {
      // Ignore storage errors cleanly; self-check remains available.
    }
  }

  void _startRecordingReference() {
    setState(() {
      _isRecordingReference = true;
      _calibrationFrames.clear();
    });
  }

  Future<void> _finishRecordingReference() async {
    final frames = List<List<Landmark3D>>.from(_calibrationFrames);
    _calibrationFrames.clear();
    if (frames.isEmpty) {
      if (mounted) {
        setState(() => _isRecordingReference = false);
      }
      return;
    }
    final pose = ReferencePose.fromCapturedFrames(
      signId: _selectedSign.id,
      language: SignLanguage.asl,
      frames: frames,
    );
    await _poseRepository.savePose(pose);
    if (!mounted) return;
    setState(() {
      _isRecordingReference = false;
      _savedReferencePose = pose;
      _matchResult = null;
      _passedAwarded = false;
    });
  }

  Future<void> _initCamera() async {
    final success = await _cameraService.initialize();
    if (mounted) {
      setState(() {
        _isCameraReady = success;
      });
    }
  }

  Future<void> _startTracking() async {
    _frameSubscription = _handTracker.frames.listen(_onFrame);
    if (mounted) {
      setState(() => _isTrackerStarting = true);
    }
    await _handTracker.start();
    if (mounted) {
      setState(() => _isTrackerStarting = false);
    }
  }

  void _onFrame(HandFrame frame) {
    if (!mounted) return;
    if (frame.hands.isEmpty) {
      if (_latestHandsLandmarks.isNotEmpty) {
        setState(() {
          _latestHandsLandmarks = const [];
        });
      }
      return;
    }

    final allImageLandmarks = frame.hands
        .map((h) => h.imageLandmarks)
        .toList(growable: false);
    final hand = frame.hands.first;

    if (_autoDetectMode) {
      final pred = _handshapeClassifier.predictBest(hand.worldLandmarks);
      if (pred == null) {
        _pendingPredictionId = null;
        _pendingPredictionStreak = 0;
        setState(() {
          _latestHandsLandmarks = allImageLandmarks;
          _latestFrameWidth = frame.imageWidth;
          _latestFrameHeight = frame.imageHeight;
          _autoPrediction = null;
          _detectedSign = null;
        });
        return;
      }

      if (pred.signId == _pendingPredictionId) {
        _pendingPredictionStreak++;
      } else {
        _pendingPredictionId = pred.signId;
        _pendingPredictionStreak = 1;
      }

      final confirmed = _pendingPredictionStreak >= 3;
      SignItem? matchedSign;
      if (confirmed) {
        for (final s in SignsDataset.allSigns) {
          if (s.id == pred.signId) {
            matchedSign = s;
            break;
          }
        }
      }

      setState(() {
        _latestHandsLandmarks = allImageLandmarks;
        _latestFrameWidth = frame.imageWidth;
        _latestFrameHeight = frame.imageHeight;
        if (confirmed) {
          _autoPrediction = pred;
          _detectedSign = matchedSign;
        }
      });
      return;
    }

    if (_isRecordingReference) {
      _calibrationFrames.add(hand.worldLandmarks);
      if (_calibrationFrames.length >= _calibrationTargetFrames) {
        _finishRecordingReference();
      } else {
        setState(() {
          _latestHandsLandmarks = allImageLandmarks;
          _latestFrameWidth = frame.imageWidth;
          _latestFrameHeight = frame.imageHeight;
        });
      }
      return;
    }

    final reference = _activeReferencePose;
    MatchResult? result;
    if (reference != null) {
      try {
        result = _poseMatcher.compare(
          hand.worldLandmarks,
          reference,
        );
      } on ArgumentError {
        return;
      }
    } else if (_hasBuiltInClassifier) {
      result = _handshapeClassifier.evaluate(
        _selectedSign.id,
        hand.worldLandmarks,
      );
    }

    if (result == null) {
      setState(() {
        _latestHandsLandmarks = allImageLandmarks;
        _latestFrameWidth = frame.imageWidth;
        _latestFrameHeight = frame.imageHeight;
      });
      return;
    }
    if (!mounted) {
      return;
    }
    final shouldAward = result.passed && !_passedAwarded;
    if (result.passed) {
      _passedAwarded = true;
    }
    setState(() {
      _latestHandsLandmarks = allImageLandmarks;
      _latestFrameWidth = frame.imageWidth;
      _latestFrameHeight = frame.imageHeight;
      _matchResult = result;
    });
    if (shouldAward) {
      widget.progressController.recordCameraTestPassed(
        signId: _selectedSign.id,
      );
    }
  }

  void _onSelfCheck() {
    if (_selfCheckAwarded) {
      return;
    }
    setState(() {
      _selfCheckAwarded = true;
    });
    widget.progressController.addXp(5);
  }

  void _selectSign(SignItem sign) {
    setState(() {
      _autoDetectMode = false;
      _autoPrediction = null;
      _detectedSign = null;
      _selectedSign = sign;
      _matchResult = null;
      _savedReferencePose = null;
      _isRecordingReference = false;
      _calibrationFrames.clear();
      _passedAwarded = false;
      _selfCheckAwarded = false;
    });
    if (widget.referencePose == null) {
      _loadSavedPose(sign.id);
    }
  }

  void _enableAutoDetect() {
    setState(() {
      _autoDetectMode = true;
      _autoPrediction = null;
      _detectedSign = null;
      _pendingPredictionId = null;
      _pendingPredictionStreak = 0;
      _matchResult = null;
      _isRecordingReference = false;
      _calibrationFrames.clear();
    });
  }

  @override
  void dispose() {
    _frameSubscription?.cancel();
    _handTracker.stop();
    _handTracker.dispose();
    if (widget.enableCameraPreview && _trackerPreview == null) {
      _cameraService.dispose();
    }
    super.dispose();
  }

  String get _statusMessage {
    if (_isTrackerStarting) {
      return platformTrackerStatusDetail(_handTracker) ??
          'Starting hand tracking...';
    }
    if (!_isLiveMode) {
      if (_isTrackerReady) {
        return _latestHandsLandmarks.isNotEmpty
            ? 'Hand detected — record a reference pose to score'
            : 'Show your hand anywhere in view';
      }
      return 'Follow the reference steps below';
    }
    final result = _matchResult;
    if (result == null) {
      return 'Show your hand anywhere in view';
    }
    return result.passed ? 'Sign Matched' : 'Adjust your hand';
  }

  Color _getStatusColor() {
    final result = _matchResult;
    if (_isLiveMode && result != null) {
      return result.passed ? AppColors.success : AppColors.error;
    }
    if (_latestHandsLandmarks.isNotEmpty) {
      return AppColors.success;
    }
    return AppColors.textSecondary;
  }

  @override
  Widget build(BuildContext context) {
    final platformPreview = _trackerPreview;
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child:
                  platformPreview ??
                  (widget.enableCameraPreview &&
                          _isCameraReady &&
                          _cameraService.controller != null
                      ? CameraPreview(_cameraService.controller!)
                      : _buildPreviewPlaceholder()),
            ),
            if (platformPreview == null && _latestHandsLandmarks.isNotEmpty)
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: HandLandmarkPainter(
                      hands: _latestHandsLandmarks,
                      sourceWidth: _latestFrameWidth,
                      sourceHeight: _latestFrameHeight,
                    ),
                  ),
                ),
              ),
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
                          icon: const Icon(
                            Icons.arrow_back_rounded,
                            color: Colors.white,
                          ),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.videocam_rounded,
                              color: AppColors.guideBorder,
                              size: 18,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _isLiveMode
                                  ? 'Live Camera Testing'
                                  : 'Practice Mode',
                              style: const TextStyle(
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
                          icon: const Icon(
                            Icons.flip_camera_ios_rounded,
                            color: Colors.white,
                          ),
                          onPressed:
                              widget.enableCameraPreview
                                  ? () async {
                                    await _cameraService.switchCamera();
                                    setState(() {});
                                  }
                                  : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 48,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: SignsDataset.allSigns.length + 1,
                      itemBuilder: (ctx, index) {
                        if (index == 0) {
                          return Padding(
                            padding: const EdgeInsets.only(right: 8.0),
                            child: ChoiceChip(
                              label: Text(
                                'Auto',
                                style: TextStyle(
                                  color:
                                      _autoDetectMode
                                          ? Colors.white
                                          : Colors.white70,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
                              selected: _autoDetectMode,
                              selectedColor: AppColors.secondary,
                              backgroundColor: Colors.black45,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                                side: BorderSide(
                                  color:
                                      _autoDetectMode
                                          ? AppColors.secondary
                                          : Colors.white24,
                                ),
                              ),
                              onSelected: (selected) {
                                if (selected) _enableAutoDetect();
                              },
                            ),
                          );
                        }
                        final sign = SignsDataset.allSigns[index - 1];
                        final isSelected =
                            !_autoDetectMode && sign.id == _selectedSign.id;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: ChoiceChip(
                            label: Text(
                              sign.symbol,
                              style: TextStyle(
                                color:
                                    isSelected ? Colors.white : Colors.white70,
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
                                color:
                                    isSelected
                                        ? AppColors.primary
                                        : Colors.white24,
                              ),
                            ),
                            onSelected: (selected) {
                              if (selected) {
                                _selectSign(sign);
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
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(context).size.height * 0.55,
                  ),
                  child: SingleChildScrollView(
                    child:
                        _autoDetectMode && _isTrackerReady
                            ? _buildAutoDetectPanel()
                            : (_isLiveMode
                                ? _buildLivePanel()
                                : _buildSelfCheckPanel()),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAutoDetectPanel() {
    final pred = _autoPrediction;
    final sign = _detectedSign;
    final hasHand = _latestHandsLandmarks.isNotEmpty;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color:
                    sign != null
                        ? AppColors.successContainer
                        : AppColors.primaryContainer,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: Text(
                  sign?.symbol ?? '?',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color:
                        sign != null
                            ? AppColors.success
                            : AppColors.primaryDark,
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
                    sign != null ? sign.title : 'Auto-Detect Mode',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    pred != null && sign != null
                        ? 'Form match: ${(pred.score * 100).round()}%'
                        : (hasHand
                            ? 'Hold a clear ASL handshape steady...'
                            : 'Show your hand anywhere in view'),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color:
                          sign != null
                              ? AppColors.success
                              : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (pred != null) ...[
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: pred.score,
              minHeight: 8,
              backgroundColor: AppColors.cardBorder,
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppColors.success,
              ),
            ),
          ),
        ],
        const SizedBox(height: 10),
        const Text(
          'Recognizes static ASL signs: A, B, C, D, F, I, L, O, S, U, V, W, Y, 3, 5, ILY — or tap any letter above to practice a specific sign.',
          style: TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildLivePanel() {
    final result = _matchResult;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildTargetRow(),
        const SizedBox(height: 12),
        if (result != null) ...[
          Text(
            'Form similarity: ${(result.score * 100).round()}%',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: result.score,
            minHeight: 8,
            backgroundColor: AppColors.surfaceVariant,
            valueColor: AlwaysStoppedAnimation<Color>(
              result.passed ? AppColors.success : AppColors.accentDark,
            ),
          ),
          const SizedBox(height: 12),
          if (!result.passed && result.feedbackHints.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final hint in result.feedbackHints) ...[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.info_rounded,
                          color: AppColors.primary,
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            hint,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                  ],
                ],
              ),
            ),
        ],
      ],
    );
  }

  Widget _buildSelfCheckPanel() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surfaceVariant,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Row(
            children: [
              Icon(Icons.info_rounded, color: AppColors.primary, size: 20),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Hand tracking unavailable — Self-check mode',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _buildTargetRow(),
        const SizedBox(height: 12),
        const Text(
          'Live hand tracking is unavailable, so no score is shown. '
          'Practice using the reference steps, then record your practice.',
          style: TextStyle(
            fontSize: 13,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 12),
        for (final step in _selectedSign.fingerSteps) ...[
          Text(
            '• $step',
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
        ],
        Text(
          'Palm orientation: ${_selectedSign.palmOrientation}',
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Tip: ${_selectedSign.tips}',
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
        if (_isTrackerReady) ...[
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _isRecordingReference ? null : _startRecordingReference,
              icon: const Icon(Icons.fiber_manual_record_rounded, size: 18),
              label: Text(
                _isRecordingReference
                    ? 'Hold sign steady (${_calibrationFrames.length}/$_calibrationTargetFrames)...'
                    : 'Record my reference pose (live tracking)',
              ),
            ),
          ),
        ],
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _onSelfCheck,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: const Text(
              'I practiced this sign',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
        ),
        if (_selfCheckAwarded) ...[
          const SizedBox(height: 8),
          const Text(
            'Self-check recorded',
            style: TextStyle(
              fontSize: 13,
              color: AppColors.success,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildTargetRow() {
    return Row(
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
                _statusMessage,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: _getStatusColor(),
                ),
              ),
            ],
          ),
        ),
        if (_isLiveMode && widget.referencePose == null)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_savedReferencePose != null && _hasBuiltInClassifier)
                TextButton(
                  onPressed: () async {
                    await _poseRepository.deletePose(_selectedSign.id);
                    if (!mounted) return;
                    setState(() {
                      _savedReferencePose = null;
                      _matchResult = null;
                      _passedAwarded = false;
                    });
                  },
                  child: const Text('Use built-in'),
                ),
              TextButton.icon(
                onPressed:
                    _isRecordingReference ? null : _startRecordingReference,
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: Text(
                  _isRecordingReference
                      ? '${_calibrationFrames.length}/$_calibrationTargetFrames'
                      : 'Record',
                ),
              ),
            ],
          ),
      ],
    );
  }

  Widget _buildPreviewPlaceholder() {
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
              child: const Icon(
                Icons.camera_alt_outlined,
                color: Colors.white70,
                size: 54,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              widget.enableCameraPreview
                  ? 'Camera unavailable'
                  : 'Camera preview disabled',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
