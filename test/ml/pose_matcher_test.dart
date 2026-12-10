import 'package:flutter_test/flutter_test.dart';
import 'package:sign_saya/ml/hand_tracker.dart';
import 'package:sign_saya/ml/matching/match_result.dart';
import 'package:sign_saya/ml/matching/pose_matcher.dart';
import 'package:sign_saya/ml/unavailable_hand_tracker.dart';

import '../support/fake_hand_tracker.dart';
import '../support/landmark_fixtures.dart' as fixtures;

void main() {
  group('PoseMatcher', () {
    test('identical pose scores 1.0, passes, no shallow pass, no hints', () {
      const matcher = PoseMatcher();
      final result = matcher.match(fixtures.openPalm(), fixtures.openPalm());

      expect(result.score, closeTo(1.0, 1e-9));
      expect(result.passed, isTrue);
      expect(result.isShallowPass, isFalse);
      expect(result.feedbackHints, isEmpty);
      expect(result.perFingerScores[FingerGroup.index], closeTo(1.0, 1e-9));
    });

    test('compare and call alias match', () {
      const matcher = PoseMatcher();
      final pose = fixtures.openPalm();

      expect(matcher.compare(pose, pose).score, closeTo(1.0, 1e-9));
      expect(matcher(pose, pose).score, closeTo(1.0, 1e-9));
    });

    test('translated and scaled copy is invariant', () {
      const matcher = PoseMatcher();
      final reference = fixtures.openPalm();
      final observed = fixtures.scale(
        fixtures.translate(reference, 5, -3, 2),
        2.5,
      );

      final result = matcher.match(observed, reference);

      expect(result.score, closeTo(1.0, 1e-6));
      expect(result.passed, isTrue);
    });

    test('rotated hand copy is invariant via palm-frame alignment', () {
      const matcher = PoseMatcher();
      final reference = fixtures.openPalm();
      // Rotate every landmark 35 degrees around Z (hand tilt).
      const cosA = 0.8191520442889918;
      const sinA = 0.573576436351046;
      final rotated = reference
          .map(
            (p) => Landmark3D(
              p.x * cosA - p.y * sinA,
              p.x * sinA + p.y * cosA,
              p.z,
            ),
          )
          .toList(growable: false);

      final result = matcher.match(rotated, reference);

      expect(result.score, closeTo(1.0, 1e-6));
      expect(result.passed, isTrue);
    });

    test('openPalm vs closedFist scores well below threshold', () {
      const matcher = PoseMatcher();
      final result = matcher.match(fixtures.openPalm(), fixtures.closedFist());

      expect(result.score, lessThan(0.5));
      expect(result.passed, isFalse);
    });

    test('shallow pass via custom threshold on identical pose', () {
      const matcher = PoseMatcher(passThreshold: 0.99, shallowPassMargin: 0.05);
      final result = matcher.match(fixtures.openPalm(), fixtures.openPalm());

      expect(result.score, closeTo(1.0, 1e-9));
      // 0.99 <= 1.0 < 0.99 + 0.05
      expect(result.passed, isTrue);
      expect(result.isShallowPass, isTrue);
    });

    test('shallow pass for slightly perturbed pose', () {
      const matcher = PoseMatcher();
      final reference = fixtures.openPalm();
      // Shift every fingertip sideways by 0.27. With total weight 30.5
      // and tip weight 2.0 each, weighted distance ~= 5 * 2 * 0.27 / 30.5
      // ~= 0.088, so score = exp(-2.5 * 0.088) ~= 0.80, inside [0.75, 0.85).
      const tipIndices = <int>[4, 8, 12, 16, 20];
      final observed = <Landmark3D>[
        for (var i = 0; i < reference.length; i++)
          if (tipIndices.contains(i))
            Landmark3D(reference[i].x + 0.27, reference[i].y, reference[i].z)
          else
            reference[i],
      ];

      final result = matcher.match(observed, reference);

      expect(result.score, greaterThanOrEqualTo(0.75));
      expect(result.score, lessThan(0.85));
      expect(result.passed, isTrue);
      expect(result.isShallowPass, isTrue);
    });

    test('feedback identifies the index finger specifically', () {
      const matcher = PoseMatcher();
      final reference = fixtures.openPalm();
      final fist = fixtures.closedFist();
      final observed = <Landmark3D>[
        for (var i = 0; i < reference.length; i++)
          (i >= 5 && i <= 8) ? fist[i] : reference[i],
      ];

      final result = matcher.match(observed, reference);
      final indexScore = result.perFingerScores[FingerGroup.index]!;

      expect(indexScore, lessThan(0.75));
      for (final group in FingerGroup.values) {
        if (group == FingerGroup.index) {
          continue;
        }
        expect(
          result.perFingerScores[group],
          greaterThan(indexScore),
          reason: '$group should score above index',
        );
        expect(result.perFingerScores[group], closeTo(1.0, 1e-9));
      }

      expect(
        result.feedbackHints.any((hint) => hint.contains('index')),
        isTrue,
        reason: 'hints: ${result.feedbackHints}',
      );
      expect(
        result.feedbackHints,
        contains('Adjust your index finger position to match the reference.'),
      );
    });

    test('throws ArgumentError for wrong length', () {
      const matcher = PoseMatcher();
      final short = fixtures.openPalm().sublist(0, 20);
      expect(
        () => matcher.match(short, fixtures.openPalm()),
        throwsArgumentError,
      );
      expect(
        () => matcher.match(fixtures.openPalm(), short),
        throwsArgumentError,
      );
    });

    test('throws ArgumentError for invalid matcher parameters', () {
      final pose = fixtures.openPalm();
      expect(
        () => const PoseMatcher(passThreshold: 1.5).match(pose, pose),
        throwsArgumentError,
      );
      expect(
        () => const PoseMatcher(shallowPassMargin: -0.1).match(pose, pose),
        throwsArgumentError,
      );
      expect(
        () => const PoseMatcher(decay: 0).match(pose, pose),
        throwsArgumentError,
      );
    });
  });

  group('medianPose', () {
    test('rejects a single-frame outlier on one landmark', () {
      final reference = fixtures.openPalm();
      final outlier = <Landmark3D>[
        for (var i = 0; i < reference.length; i++)
          i == 8
              ? Landmark3D(
                reference[i].x + 10,
                reference[i].y + 10,
                reference[i].z + 10,
              )
              : reference[i],
      ];
      final frames = <List<Landmark3D>>[
        reference,
        reference,
        outlier,
        reference,
        reference,
      ];

      final result = medianPose(frames);

      expect(result[8].x, closeTo(reference[8].x, 1e-9));
      expect(result[8].y, closeTo(reference[8].y, 1e-9));
      expect(result[8].z, closeTo(reference[8].z, 1e-9));
      for (var i = 0; i < reference.length; i++) {
        expect(result[i].x, closeTo(reference[i].x, 1e-9));
        expect(result[i].y, closeTo(reference[i].y, 1e-9));
        expect(result[i].z, closeTo(reference[i].z, 1e-9));
      }

      // Static delegate agrees with the top-level function.
      expect(PoseMatcher.medianPose(frames), result);
    });

    test('even count averages the two middle values', () {
      final reference = fixtures.openPalm();
      final shifted = fixtures.translate(reference, 2, 0, 0);

      final result = medianPose(<List<Landmark3D>>[reference, shifted]);

      for (var i = 0; i < reference.length; i++) {
        expect(result[i].x, closeTo(reference[i].x + 1, 1e-9));
        expect(result[i].y, closeTo(reference[i].y, 1e-9));
        expect(result[i].z, closeTo(reference[i].z, 1e-9));
      }
    });

    test('validates frames', () {
      expect(() => medianPose(<List<Landmark3D>>[]), throwsArgumentError);
      expect(
        () => medianPose(<List<Landmark3D>>[<Landmark3D>[]]),
        throwsArgumentError,
      );
      expect(
        () => medianPose(<List<Landmark3D>>[
          fixtures.openPalm(),
          fixtures.openPalm().sublist(0, 20),
        ]),
        throwsArgumentError,
      );
    });
  });

  group('HandTracker contracts', () {
    test('FakeHandTracker emits frames and honors lifecycle', () async {
      final tracker = FakeHandTracker();
      expect(tracker.availability, HandTrackingAvailability.ready);

      await tracker.start();

      final frame = HandFrame(timestampMs: 42, hands: const []);
      final received = tracker.frames.first;
      tracker.addFrame(frame);
      expect(await received, same(frame));

      // Aliases delegate to addFrame.
      final receivedPush = tracker.frames.first;
      tracker.pushFrame(frame);
      expect(await receivedPush, same(frame));

      final receivedEmit = tracker.frames.first;
      tracker.emit(frame);
      expect(await receivedEmit, same(frame));

      await tracker.stop();
      await tracker.dispose();
      // dispose is idempotent.
      await tracker.dispose();
      expect(() => tracker.addFrame(frame), throwsStateError);
    });

    test(
      'UnavailableHandTracker reports availability and emits nothing',
      () async {
        final tracker = const UnavailableHandTracker(
          HandTrackingAvailability.modelMissing,
        );

        expect(tracker.availability, HandTrackingAvailability.modelMissing);
        await tracker.start();
        await expectLater(tracker.frames, emitsDone);
        await tracker.stop();
        await tracker.dispose();
      },
    );
  });

  group('pose fixtures', () {
    test('all fixtures have 21 landmarks with the scale anchor', () {
      final poses = <List<Landmark3D>>[
        fixtures.openPalm(),
        fixtures.closedFist(),
        fixtures.pointIndex(),
        fixtures.letterL(),
      ];
      for (final pose in poses) {
        expect(pose, hasLength(21));
        expect(pose[0], const Landmark3D(0, 0, 0));
        expect(pose[9], const Landmark3D(0, 1, 0));
      }
    });
  });
}
