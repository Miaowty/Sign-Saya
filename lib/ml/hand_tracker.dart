enum Handedness { left, right, unknown }

enum HandTrackingAvailability {
  ready,
  noCamera,
  permissionDenied,
  modelMissing,
  runtimeUnavailable,
  unsupportedPlatform,
}

class Landmark3D {
  final double x;
  final double y;
  final double z;

  const Landmark3D(this.x, this.y, this.z);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Landmark3D && other.x == x && other.y == y && other.z == z;

  @override
  int get hashCode => Object.hash(x, y, z);

  @override
  String toString() => 'Landmark3D(x: $x, y: $y, z: $z)';
}

class Landmark2D {
  final double x;
  final double y;
  final double z;

  const Landmark2D(this.x, this.y, this.z);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Landmark2D && other.x == x && other.y == y && other.z == z;

  @override
  int get hashCode => Object.hash(x, y, z);

  @override
  String toString() => 'Landmark2D(x: $x, y: $y, z: $z)';
}

class HandObservation {
  final Handedness handedness;
  final double handednessScore;
  final List<Landmark3D> worldLandmarks;
  final List<Landmark2D> imageLandmarks;

  const HandObservation({
    required this.handedness,
    required this.handednessScore,
    required this.worldLandmarks,
    required this.imageLandmarks,
  });
}

class HandFrame {
  final int timestampMs;
  final List<HandObservation> hands;
  final int imageWidth;
  final int imageHeight;

  const HandFrame({
    required this.timestampMs,
    required this.hands,
    this.imageWidth = 0,
    this.imageHeight = 0,
  });
}

abstract interface class HandTracker {
  Future<void> start();

  Stream<HandFrame> get frames;

  Future<void> stop();

  Future<void> dispose();

  HandTrackingAvailability get availability;
}
