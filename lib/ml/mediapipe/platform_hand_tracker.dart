import 'package:flutter/widgets.dart';

import '../hand_tracker.dart';
import 'platform_hand_tracker_stub.dart'
    if (dart.library.js_interop) 'platform_hand_tracker_web.dart';

/// Creates the platform-appropriate [HandTracker].
///
/// On browsers, uses a single `getUserMedia` stream shared between the live
/// preview and `mediapipe_vision` self-hosted WASM.
/// On non-web platforms without a native frame bridge yet, falls back cleanly
/// to [UnavailableHandTracker].
HandTracker createPlatformHandTracker() => createPlatformHandTrackerImpl();

/// Returns a platform-native preview widget owned by [tracker] when the
/// tracker manages the camera stream directly (e.g. browser `<video>`), or
/// `null` when the caller should render its own preview.
Widget? buildPlatformTrackerPreview(HandTracker tracker) =>
    buildPlatformTrackerPreviewImpl(tracker);

/// Optional human-readable error/status detail from the platform tracker.
String? platformTrackerStatusDetail(HandTracker tracker) =>
    platformTrackerStatusDetailImpl(tracker);
