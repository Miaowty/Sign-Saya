import 'package:flutter/widgets.dart';

import '../hand_tracker.dart';
import '../unavailable_hand_tracker.dart';

HandTracker createPlatformHandTrackerImpl() {
  return const UnavailableHandTracker(
    HandTrackingAvailability.runtimeUnavailable,
  );
}

Widget? buildPlatformTrackerPreviewImpl(HandTracker tracker) => null;

String? platformTrackerStatusDetailImpl(HandTracker tracker) => null;
