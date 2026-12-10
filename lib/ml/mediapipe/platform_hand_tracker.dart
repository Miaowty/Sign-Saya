import '../hand_tracker.dart';
import 'platform_hand_tracker_stub.dart'
    if (dart.library.js_interop) 'platform_hand_tracker_web.dart';

/// Creates the platform-appropriate [HandTracker].
///
/// On browsers, uses `getUserMedia` + `mediapipe_vision` self-hosted WASM.
/// On non-web platforms without a native frame bridge yet, falls back cleanly
/// to [UnavailableHandTracker].
HandTracker createPlatformHandTracker() => createPlatformHandTrackerImpl();
