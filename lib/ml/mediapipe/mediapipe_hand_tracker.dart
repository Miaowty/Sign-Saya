import 'dart:async';

import 'package:mediapipe_vision/mediapipe_vision.dart';

import '../hand_tracker.dart';

/// Maps a MediaPipe [HandLandmarkerResult] into our MediaPipe-free [HandFrame].
HandFrame mapHandLandmarkerResult(HandLandmarkerResult result) {
  final handCount = result.handWorldLandmarks.length;
  final observations = <HandObservation>[];

  for (var i = 0; i < handCount; i++) {
    final rawWorld = result.handWorldLandmarks[i];
    final rawImage = i < result.handLandmarks.length
        ? result.handLandmarks[i]
        : const <NormalizedLandmark>[];
    if (rawWorld.length != 21 || rawImage.length != 21) {
      continue;
    }

    var handedness = Handedness.unknown;
    var handednessScore = 0.0;
    if (i < result.handedness.length && result.handedness[i].isNotEmpty) {
      final top = result.handedness[i].first;
      final label = (top.categoryName ?? '').toLowerCase();
      if (label == 'left') {
        handedness = Handedness.left;
      } else if (label == 'right') {
        handedness = Handedness.right;
      }
      handednessScore = top.score;
    }

    observations.add(
      HandObservation(
        handedness: handedness,
        handednessScore: handednessScore,
        worldLandmarks: rawWorld
            .map((lm) => Landmark3D(lm.x, lm.y, lm.z))
            .toList(growable: false),
        imageLandmarks: rawImage
            .map((lm) => Landmark2D(lm.x, lm.y, lm.z))
            .toList(growable: false),
      ),
    );
  }

  return HandFrame(
    timestampMs: result.timestampMilliseconds ?? 0,
    hands: observations,
    imageWidth: result.imageWidth,
    imageHeight: result.imageHeight,
  );
}

/// Core MediaPipe [HandLandmarker] wrapper in live-stream mode.
///
/// No MediaPipe types escape `lib/ml/mediapipe/`.
class MediapipeHandLandmarkerRunner {
  MediapipeHandLandmarkerRunner({this.webRuntimeBaseUrl = 'mediapipe/'});

  final String webRuntimeBaseUrl;
  HandLandmarker? _landmarker;
  StreamSubscription<HandLandmarkerResult>? _resultSub;
  final StreamController<HandFrame> _controller =
      StreamController<HandFrame>.broadcast();
  int _lastTimestampMs = -1;
  bool _disposed = false;

  Stream<HandFrame> get frames => _controller.stream;
  bool get isReady => _landmarker != null && !_disposed;

  Future<HandTrackingAvailability> open() async {
    if (_disposed) {
      return HandTrackingAvailability.runtimeUnavailable;
    }
    if (_landmarker != null) {
      return HandTrackingAvailability.ready;
    }
    try {
      MediaPipeWebRuntime.baseUrl = webRuntimeBaseUrl;
      final landmarker = await HandLandmarker.create(
        HandLandmarkerOptions(
          model: VisionModels.handLandmarker,
          runningMode: RunningMode.liveStream,
          numHands: 2,
        ),
      );
      _landmarker = landmarker;
      _resultSub = landmarker.results.listen(
        (result) {
          if (!_disposed && !_controller.isClosed) {
            _controller.add(mapHandLandmarkerResult(result));
          }
        },
        onError: (_) {},
      );
      return HandTrackingAvailability.ready;
    } on RuntimeUnavailableException {
      return HandTrackingAvailability.runtimeUnavailable;
    } catch (_) {
      return HandTrackingAvailability.runtimeUnavailable;
    }
  }

  /// Submits a frame with a guaranteed strictly-increasing timestamp.
  void submit(VisionImage image, {required int timestampMs}) {
    final landmarker = _landmarker;
    if (landmarker == null || _disposed) {
      return;
    }
    final nextTs = timestampMs > _lastTimestampMs
        ? timestampMs
        : _lastTimestampMs + 1;
    _lastTimestampMs = nextTs;
    try {
      landmarker.detectAsync(image, timestampMilliseconds: nextTs);
    } catch (_) {
      // Ignore dropped/late frames cleanly.
    }
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await _resultSub?.cancel();
    _resultSub = null;
    await _landmarker?.dispose();
    _landmarker = null;
    if (!_controller.isClosed) {
      await _controller.close();
    }
  }
}
