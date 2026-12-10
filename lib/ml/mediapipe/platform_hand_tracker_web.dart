import 'dart:async';
import 'dart:js_interop';

import 'package:mediapipe_vision/mediapipe_vision.dart';
import 'package:web/web.dart' as web;

import '../hand_tracker.dart';
import 'mediapipe_hand_tracker.dart';

HandTracker createPlatformHandTrackerImpl() => WebMediapipeHandTracker();

/// Browser [HandTracker] using `getUserMedia` + `createImageBitmap` +
/// `mediapipe_vision` self-hosted WASM runtime.
class WebMediapipeHandTracker implements HandTracker {
  final MediapipeHandLandmarkerRunner _runner = MediapipeHandLandmarkerRunner();

  HandTrackingAvailability _availability = HandTrackingAvailability.ready;
  web.MediaStream? _mediaStream;
  web.HTMLVideoElement? _video;
  Timer? _pumpTimer;
  bool _running = false;
  bool _inFlight = false;
  bool _disposed = false;

  @override
  HandTrackingAvailability get availability => _availability;

  @override
  Stream<HandFrame> get frames => _runner.frames;

  @override
  Future<void> start() async {
    if (_disposed || _running) return;
    _running = true;

    final status = await _runner.open();
    if (status != HandTrackingAvailability.ready) {
      _availability = status;
      _running = false;
      return;
    }

    try {
      final constraints = web.MediaStreamConstraints(
        video: <String, Object>{'facingMode': 'user'}.jsify()!,
        audio: false.toJS,
      );
      final stream = await web.window.navigator.mediaDevices
          .getUserMedia(constraints)
          .toDart;
      if (_disposed || !_running) {
        _stopTracks(stream);
        return;
      }

      _mediaStream = stream;
      final video = web.HTMLVideoElement()
        ..srcObject = stream
        ..muted = true
        ..playsInline = true
        ..autoplay = true;
      await video.play().toDart;
      _video = video;
      _availability = HandTrackingAvailability.ready;

      // Pump browser video frames at ~15 FPS; MediaPipe drops excess frames.
      _pumpTimer = Timer.periodic(
        const Duration(milliseconds: 66),
        (_) => _captureFrame(),
      );
    } catch (_) {
      _availability = HandTrackingAvailability.permissionDenied;
      _running = false;
    }
  }

  Future<void> _captureFrame() async {
    if (!_running || _disposed || _inFlight) return;
    final video = _video;
    if (video == null || video.readyState < 2) return;
    final width = video.videoWidth;
    final height = video.videoHeight;
    if (width <= 0 || height <= 0) return;

    _inFlight = true;
    try {
      final bitmap = await web.window.createImageBitmap(video).toDart;
      if (!_running || _disposed) {
        bitmap.close();
        return;
      }
      final image = VisionImage.fromBrowserFrame(
        bitmap,
        width: width,
        height: height,
      );
      _runner.submit(
        image,
        timestampMs: DateTime.now().millisecondsSinceEpoch,
      );
    } catch (_) {
      // Skip frame on transient browser capture failure.
    } finally {
      _inFlight = false;
    }
  }

  void _stopTracks(web.MediaStream? stream) {
    if (stream == null) return;
    final tracks = stream.getTracks().toDart;
    for (final track in tracks) {
      track.stop();
    }
  }

  @override
  Future<void> stop() async {
    _running = false;
    _pumpTimer?.cancel();
    _pumpTimer = null;
    _stopTracks(_mediaStream);
    _mediaStream = null;
    _video?.srcObject = null;
    _video = null;
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await stop();
    await _runner.dispose();
  }
}
