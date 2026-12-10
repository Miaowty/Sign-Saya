import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sign_saya/data/models/provenance.dart';
import 'package:sign_saya/data/models/reference_pose.dart';
import 'package:sign_saya/data/models/sign_language.dart';
import 'package:sign_saya/data/repositories/reference_pose_repository.dart';
import 'package:sign_saya/ml/hand_tracker.dart';

import '../support/landmark_fixtures.dart';

void expectPoseEquals(ReferencePose actual, ReferencePose expected) {
  expect(actual.signId, expected.signId);
  expect(actual.language, expected.language);
  expect(actual.landmarks, expected.landmarks);
  expect(actual.scaleHint, expected.scaleHint);
  expect(actual.provenance.kind, expected.provenance.kind);
  expect(actual.provenance.source, expected.provenance.source);
  expect(actual.provenance.region, expected.provenance.region);
  expect(actual.provenance.note, expected.provenance.note);
  expect(
    actual.capturedAt.isAtSameMomentAs(expected.capturedAt),
    isTrue,
    reason: '${actual.capturedAt} != ${expected.capturedAt}',
  );
}

ReferencePose buildPose() {
  return ReferencePose(
    signId: 'asl_sign_a',
    language: SignLanguage.asl,
    landmarks: openPalm(),
    scaleHint: 0.09,
    provenance: const Provenance(
      kind: ContentProvenance.learnerCalibrated,
      source: 'learner-device',
      region: 'US',
      note: 'Recorded on-device by the learner.',
    ),
    capturedAt: DateTime.utc(2026, 12, 10, 8, 30, 15, 123, 456),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('ReferencePose JSON round-trip preserves every field', () {
    final pose = buildPose();

    final decoded =
        jsonDecode(jsonEncode(pose.toJson())) as Map<String, dynamic>;
    final restored = ReferencePose.fromJson(decoded);

    expectPoseEquals(restored, pose);
    expect(restored.capturedAt.microsecondsSinceEpoch,
        pose.capturedAt.microsecondsSinceEpoch);
  });

  test('fromCapturedFrames median rejects a single-frame outlier spike', () {
    final normal = openPalm();
    final spiked = [...openPalm()];
    spiked[8] = Landmark3D(spiked[8].x + 10, spiked[8].y, spiked[8].z);
    final capturedAt = DateTime.utc(2026, 12, 10, 9, 0);

    final pose = ReferencePose.fromCapturedFrames(
      signId: 'fsl_hello',
      language: SignLanguage.fsl,
      frames: [normal, openPalm(), openPalm(), openPalm(), spiked],
      capturedAt: capturedAt,
      region: 'PH',
    );

    expect(pose.landmarks, normal);
    expect(pose.landmarks[8], normal[8]);

    final wrist = pose.landmarks[0];
    final middleMcp = pose.landmarks[9];
    final dx = middleMcp.x - wrist.x;
    final dy = middleMcp.y - wrist.y;
    final dz = middleMcp.z - wrist.z;
    final expectedScale = math.sqrt(dx * dx + dy * dy + dz * dz);
    expect(pose.scaleHint, greaterThan(0));
    expect(pose.scaleHint, closeTo(expectedScale, 1e-12));

    expect(pose.provenance.kind, ContentProvenance.learnerCalibrated);
    expect(pose.provenance.region, 'PH');
    expect(pose.provenance.note, 'Recorded on-device by the learner.');
    expect(pose.capturedAt.isAtSameMomentAs(capturedAt), isTrue);
  });

  test('fromCapturedFrames throws ArgumentError on empty frames', () {
    expect(
      () => ReferencePose.fromCapturedFrames(
        signId: 'asl_sign_a',
        language: SignLanguage.asl,
        frames: const [],
      ),
      throwsArgumentError,
    );
  });

  test('SharedPreferences repository saves, loads, lists and deletes', () async {
    final repo = SharedPreferencesReferencePoseRepository();
    final pose = buildPose();

    await repo.savePose(pose);

    final loaded = await repo.loadPose(pose.signId);
    expect(loaded, isNotNull);
    expectPoseEquals(loaded!, pose);
    expect(await repo.listCalibratedSignIds(), contains(pose.signId));

    await repo.deletePose(pose.signId);

    expect(await repo.loadPose(pose.signId), isNull);
    expect(await repo.listCalibratedSignIds(), isEmpty);
  });

  test('loadPose returns null instead of throwing on corrupt JSON', () async {
    SharedPreferences.setMockInitialValues({
      'signsaya_pose_asl_sign_a': 'this is not json {{{',
    });

    final repo = SharedPreferencesReferencePoseRepository();

    expect(await repo.loadPose('asl_sign_a'), isNull);
  });
}
