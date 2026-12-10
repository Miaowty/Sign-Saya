import 'hand_tracker.dart';

class UnavailableHandTracker implements HandTracker {
  @override
  final HandTrackingAvailability availability;

  const UnavailableHandTracker(this.availability);

  @override
  Stream<HandFrame> get frames => Stream<HandFrame>.empty();

  @override
  Future<void> start() async {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> dispose() async {}
}
