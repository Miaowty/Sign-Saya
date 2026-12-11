import '../hand_tracker.dart';

/// Exponential moving average (EMA) smoother over MediaPipe's 21 3D hand
/// landmarks to reduce frame-to-frame webcam jitter without adding heavy lag.
class LandmarkSmoother {
  LandmarkSmoother({this.alpha = 0.45}) {
    if (!alpha.isFinite || alpha <= 0 || alpha > 1) {
      throw ArgumentError.value(alpha, 'alpha', 'Must be in (0, 1].');
    }
  }

  final double alpha;
  List<Landmark3D>? _previous;

  /// Smooths [current] against the previous smoothed pose.
  List<Landmark3D> smooth(List<Landmark3D> current) {
    if (current.length != 21) return current;
    final prev = _previous;
    if (prev == null || prev.length != 21) {
      _previous = List<Landmark3D>.unmodifiable(current);
      return _previous!;
    }

    final inv = 1.0 - alpha;
    final next = List<Landmark3D>.generate(21, (i) {
      final c = current[i];
      final p = prev[i];
      return Landmark3D(
        alpha * c.x + inv * p.x,
        alpha * c.y + inv * p.y,
        alpha * c.z + inv * p.z,
      );
    }, growable: false);

    _previous = next;
    return next;
  }

  /// Clears smoothing history (call when the hand leaves view).
  void reset() {
    _previous = null;
  }
}
