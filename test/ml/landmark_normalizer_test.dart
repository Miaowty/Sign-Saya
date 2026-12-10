import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:sign_saya/ml/hand_tracker.dart';
import 'package:sign_saya/ml/matching/landmark_normalizer.dart';

import '../support/landmark_fixtures.dart' as fixtures;

void main() {
  group('LandmarkNormalizer', () {
    test('normalizes openPalm: length 21, wrist at origin, scale 1', () {
      final normalized = LandmarkNormalizer().normalize(fixtures.openPalm());

      expect(normalized, hasLength(21));
      expect(normalized[0].x, closeTo(0, 1e-12));
      expect(normalized[0].y, closeTo(0, 1e-12));
      expect(normalized[0].z, closeTo(0, 1e-12));

      final wrist = normalized[0];
      final middleMcp = normalized[9];
      final dx = middleMcp.x - wrist.x;
      final dy = middleMcp.y - wrist.y;
      final dz = middleMcp.z - wrist.z;
      final distance = math.sqrt(dx * dx + dy * dy + dz * dz);
      expect(distance, closeTo(1, 1e-12));
    });

    test('translation and scaling normalize identically', () {
      final original = fixtures.openPalm();
      final transformed = fixtures.scale(
        fixtures.translate(original, 5, -3, 2),
        2.5,
      );

      final normalizedOriginal = LandmarkNormalizer().normalize(original);
      final normalizedTransformed = LandmarkNormalizer().normalize(transformed);

      expect(normalizedTransformed, hasLength(21));
      for (var i = 0; i < 21; i++) {
        expect(
          normalizedTransformed[i].x,
          closeTo(normalizedOriginal[i].x, 1e-9),
          reason: 'x of landmark $i',
        );
        expect(
          normalizedTransformed[i].y,
          closeTo(normalizedOriginal[i].y, 1e-9),
          reason: 'y of landmark $i',
        );
        expect(
          normalizedTransformed[i].z,
          closeTo(normalizedOriginal[i].z, 1e-9),
          reason: 'z of landmark $i',
        );
      }
    });

    test('call and normalizePose delegate to normalize', () {
      final pose = fixtures.openPalm();
      final normalizer = LandmarkNormalizer();

      expect(normalizer.call(pose), normalizer.normalize(pose));
      expect(
        LandmarkNormalizer.normalizePose(pose),
        normalizer.normalize(pose),
      );
    });

    test('throws ArgumentError for wrong length', () {
      final short = fixtures.openPalm().sublist(0, 20);
      expect(() => LandmarkNormalizer().normalize(short), throwsArgumentError);
    });

    test('throws ArgumentError for all-identical points', () {
      final degenerate = List<Landmark3D>.filled(21, const Landmark3D(1, 2, 3));
      expect(
        () => LandmarkNormalizer().normalize(degenerate),
        throwsArgumentError,
      );
    });

    test('throws ArgumentError for non-finite coordinates', () {
      final pose = fixtures.openPalm();
      final bad = <Landmark3D>[
        ...pose.sublist(0, 4),
        Landmark3D(double.nan, 0, 0),
        ...pose.sublist(5),
      ];
      expect(() => LandmarkNormalizer().normalize(bad), throwsArgumentError);
    });
  });
}
