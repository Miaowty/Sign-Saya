import 'dart:async';
import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:flutter/widgets.dart';
import 'package:mediapipe_vision/mediapipe_vision.dart';
import 'package:web/web.dart' as web;

import '../hand_tracker.dart';
import 'mediapipe_hand_tracker.dart';

int _nextWebViewId = 0;

HandTracker createPlatformHandTrackerImpl() => WebMediapipeHandTracker();

Widget? buildPlatformTrackerPreviewImpl(HandTracker tracker) {
  if (tracker is WebMediapipeHandTracker) {
    return tracker.buildPreview();
  }
  return null;
}

String? platformTrackerStatusDetailImpl(HandTracker tracker) {
  if (tracker is WebMediapipeHandTracker) {
    return tracker.statusDetail;
  }
  return null;
}

/// Browser [HandTracker] using a single `getUserMedia` `<video>` element shared
/// between the full-screen preview and `mediapipe_vision` self-hosted WASM.
class WebMediapipeHandTracker implements HandTracker {
  WebMediapipeHandTracker() : _viewType = 'sign-saya-webcam-${_nextWebViewId++}' {
    _video = web.HTMLVideoElement()
      ..muted = true
      ..playsInline = true
      ..autoplay = true
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.objectFit = 'cover'
      ..style.transform = 'scaleX(-1)';

    ui_web.platformViewRegistry.registerViewFactory(
      _viewType,
      (int viewId) => _video,
    );
  }

  final String _viewType;
  final MediapipeHandLandmarkerRunner _runner = MediapipeHandLandmarkerRunner();
  late final web.HTMLVideoElement _video;

  HandTrackingAvailability _availability = HandTrackingAvailability.ready;
  String? _statusDetail = 'Starting camera & MediaPipe...';
  web.MediaStream? _mediaStream;
  Timer? _pumpTimer;
  bool _running = false;
  bool _inFlight = false;
  bool _disposed = false;

  String? get statusDetail => _statusDetail;

  Widget buildPreview() => HtmlElementView(viewType: _viewType);

  @override
  HandTrackingAvailability get availability => _availability;

  @override
  Stream<HandFrame> get frames => _runner.frames.map((frame) {
    if (frame.imageWidth > 0 && frame.imageHeight > 0) {
      return frame;
    }
    return HandFrame(
      timestampMs: frame.timestampMs,
      hands: frame.hands,
      imageWidth: _video.videoWidth,
      imageHeight: _video.videoHeight,
    );
  });

  @override
  Future<void> start() async {
    if (_disposed || _running) return;
    _running = true;

    // 1. Open webcam first so the user sees live video immediately.
    try {
      final constraints = web.MediaStreamConstraints(
        video: <String, Object>{
          'facingMode': 'user',
          'width': <String, Object>{'ideal': 1280},
          'height': <String, Object>{'ideal': 720},
        }.jsify()!,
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
      _video.srcObject = stream;
      await _video.play().toDart;
    } catch (e) {
      _availability = HandTrackingAvailability.permissionDenied;
      _statusDetail = 'Camera access denied or busy: $e';
      _running = false;
      return;
    }

    // 2. Initialize MediaPipe Hand Landmarker (self-hosted WASM + bundled model).
    _statusDetail = 'Loading MediaPipe hand model...';
    final status = await _runner.open();
    if (_disposed || !_running) return;
    if (status != HandTrackingAvailability.ready) {
      _availability = status;
      _statusDetail = 'MediaPipe runtime unavailable in this browser.';
      return;
    }

    _availability = HandTrackingAvailability.ready;
    _statusDetail = null;

    // 3. Pump browser video frames at ~15 FPS; MediaPipe drops excess frames.
    _pumpTimer = Timer.periodic(
      const Duration(milliseconds: 66),
      (_) => _captureFrame(),
    );
  }

  Future<void> _captureFrame() async {
    if (!_running || _disposed || _inFlight) return;
    if (_video.readyState < 2) return;
    final width = _video.videoWidth;
    final height = _video.videoHeight;
    if (width <= 0 || height <= 0) return;

    _inFlight = true;
    try {
      final bitmap = await web.window.createImageBitmap(_video).toDart;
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
      // Skip transient frame capture errors.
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
    _video.srcObject = null;
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await stop();
    await _runner.dispose();
  }
}
