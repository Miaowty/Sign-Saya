import 'dart:async';

import 'package:sign_saya/ml/hand_tracker.dart';

/// Test double for [HandTracker] backed by a broadcast [StreamController].
///
/// [start] and [addFrame] throw a [StateError] after [dispose] has been
/// called. [stop] is a no-op and does not close the controller, so frames
/// can still be pushed after a stop. [dispose] closes the controller and
/// is idempotent.
class FakeHandTracker implements HandTracker {
  FakeHandTracker({this.availability = HandTrackingAvailability.ready});

  @override
  final HandTrackingAvailability availability;

  final StreamController<HandFrame> _controller =
      StreamController<HandFrame>.broadcast();

  bool _disposed = false;

  bool get isDisposed => _disposed;

  @override
  Stream<HandFrame> get frames => _controller.stream;

  @override
  Future<void> start() async {
    if (_disposed) {
      throw StateError('FakeHandTracker has been disposed.');
    }
  }

  void addFrame(HandFrame frame) {
    if (_disposed) {
      throw StateError('FakeHandTracker has been disposed.');
    }
    _controller.add(frame);
  }

  void pushFrame(HandFrame frame) => addFrame(frame);

  void emit(HandFrame frame) => addFrame(frame);

  @override
  Future<void> stop() async {}

  @override
  Future<void> dispose() async {
    if (_disposed) {
      return;
    }
    _disposed = true;
    await _controller.close();
  }
}
