import '../hand_tracker.dart';
import '../unavailable_hand_tracker.dart';

HandTracker createPlatformHandTrackerImpl() {
  return const UnavailableHandTracker(
    HandTrackingAvailability.runtimeUnavailable,
  );
}
