import 'dart:math' as math;

import '../hand_tracker.dart';

class LandmarkNormalizer {
  const LandmarkNormalizer();

  List<Landmark3D> call(List<Landmark3D> points) => normalize(points);

  static List<Landmark3D> normalizePose(List<Landmark3D> points) {
    return const LandmarkNormalizer().normalize(points);
  }

  List<Landmark3D> normalize(List<Landmark3D> points) {
    if (points.length != 21) {
      throw ArgumentError.value(
        points.length,
        'points',
        'Expected exactly 21 landmarks.',
      );
    }

    for (final point in points) {
      if (!point.x.isFinite || !point.y.isFinite || !point.z.isFinite) {
        throw ArgumentError.value(
          point,
          'points',
          'All landmark coordinates must be finite.',
        );
      }
    }

    final wrist = points[0];
    final translated = List<Landmark3D>.generate(points.length, (index) {
      final point = points[index];
      return Landmark3D(
        point.x - wrist.x,
        point.y - wrist.y,
        point.z - wrist.z,
      );
    }, growable: false);

    final middleMcp = translated[9];
    var scale = math.sqrt(
      middleMcp.x * middleMcp.x +
          middleMcp.y * middleMcp.y +
          middleMcp.z * middleMcp.z,
    );

    if (scale <= 1e-12) {
      var maxDistance = 0.0;
      for (final point in translated) {
        final distance = math.sqrt(
          point.x * point.x + point.y * point.y + point.z * point.z,
        );
        if (distance > maxDistance) {
          maxDistance = distance;
        }
      }
      scale = maxDistance;
    }

    if (scale <= 1e-12) {
      throw ArgumentError.value(
        points,
        'points',
        'Landmarks have zero scale (all points coincide with the wrist).',
      );
    }

    return List<Landmark3D>.generate(translated.length, (index) {
      final point = translated[index];
      return Landmark3D(point.x / scale, point.y / scale, point.z / scale);
    }, growable: false);
  }
}
