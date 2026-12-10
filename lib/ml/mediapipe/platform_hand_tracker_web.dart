import 'dart:async';
import 'dart:js_interop';
import 'dart:math' as math;
import 'dart:ui_web' as ui_web;

import 'package:flutter/widgets.dart';
import 'package:mediapipe_vision/mediapipe_vision.dart';
import 'package:web/web.dart' as web;

import '../hand_tracker.dart';
import 'hand_landmark_painter.dart';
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

/// Browser [HandTracker] using a single `getUserMedia` `<video>` and a sibling
/// `<canvas>` inside the same DOM container with identical intrinsic resolution
/// (`videoWidth x videoHeight`) and identical CSS (`object-fit: cover` +
/// `scaleX(-1)`), guaranteeing pixel-exact landmark alignment in every viewport.
class WebMediapipeHandTracker implements HandTracker {
  WebMediapipeHandTracker() : _viewType = 'sign-saya-webcam-${_nextWebViewId++}' {
    _container = web.HTMLDivElement()
      ..style.position = 'relative'
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.overflow = 'hidden'
      ..style.backgroundColor = '#000';

    _video = web.HTMLVideoElement()
      ..muted = true
      ..playsInline = true
      ..autoplay = true
      ..style.position = 'absolute'
      ..style.top = '0'
      ..style.left = '0'
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.objectFit = 'cover'
      ..style.transform = 'scaleX(-1)';

    _overlay = web.HTMLCanvasElement()
      ..style.position = 'absolute'
      ..style.top = '0'
      ..style.left = '0'
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.objectFit = 'cover'
      ..style.transform = 'scaleX(-1)'
      ..style.pointerEvents = 'none';

    _container
      ..append(_video)
      ..append(_overlay);

    ui_web.platformViewRegistry.registerViewFactory(
      _viewType,
      (int viewId) => _container,
    );
  }

  final String _viewType;
  final MediapipeHandLandmarkerRunner _runner = MediapipeHandLandmarkerRunner();
  late final web.HTMLDivElement _container;
  late final web.HTMLVideoElement _video;
  late final web.HTMLCanvasElement _overlay;

  HandTrackingAvailability _availability = HandTrackingAvailability.ready;
  String? _statusDetail = 'Starting camera & MediaPipe...';
  web.MediaStream? _mediaStream;
  StreamSubscription<HandFrame>? _drawSub;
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

  void _drawOverlay(HandFrame frame) {
    final w = _video.videoWidth;
    final h = _video.videoHeight;
    if (w <= 0 || h <= 0) return;

    if (_overlay.width != w || _overlay.height != h) {
      _overlay.width = w;
      _overlay.height = h;
    }

    final ctx = _overlay.getContext('2d') as web.CanvasRenderingContext2D?;
    if (ctx == null) return;
    ctx.clearRect(0, 0, w, h);

    if (frame.hands.isEmpty) return;

    // Scale stroke/dot size proportionally to native video resolution so it
    // stays crisp across 480p, 720p, and 1080p webcams.
    final unit = math.max(w, h) / 720.0;
    ctx.lineWidth = 4.0 * unit;
    ctx.lineCap = 'round';
    ctx.strokeStyle = '#14B8A6'.toJS;

    for (final hand in frame.hands) {
      final pts = hand.imageLandmarks;
      if (pts.length != 21) continue;

      ctx.beginPath();
      for (final (a, b) in kHandSkeletonConnections) {
        ctx.moveTo(pts[a].x * w, pts[a].y * h);
        ctx.lineTo(pts[b].x * w, pts[b].y * h);
      }
      ctx.stroke();

      for (var i = 0; i < pts.length; i++) {
        final x = pts[i].x * w;
        final y = pts[i].y * h;
        final isTip = i == 4 || i == 8 || i == 12 || i == 16 || i == 20;
        final r = (isTip ? 7.0 : 5.0) * unit;

        ctx.beginPath();
        ctx.fillStyle = '#FFFFFF'.toJS;
        ctx.arc(x, y, r + 2.0 * unit, 0, math.pi * 2);
        ctx.fill();

        ctx.beginPath();
        ctx.fillStyle = '#F59E0B'.toJS;
        ctx.arc(x, y, r, 0, math.pi * 2);
        ctx.fill();
      }
    }
  }

  @override
  Future<void> start() async {
    if (_disposed || _running) return;
    _running = true;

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
    _drawSub = _runner.frames.listen(_drawOverlay);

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
    await _drawSub?.cancel();
    _drawSub = null;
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
