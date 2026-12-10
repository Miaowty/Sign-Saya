import 'dart:math' as math;

import '../../ml/hand_tracker.dart';
import '../../ml/matching/pose_matcher.dart';
import 'provenance.dart';
import 'sign_language.dart';

/// A 21-landmark reference pose calibrated on-device by the learner
/// for a single sign.
class ReferencePose {
  ReferencePose({
    required this.signId,
    required this.language,
    required List<Landmark3D> landmarks,
    required this.scaleHint,
    required this.provenance,
    required this.capturedAt,
  }) : landmarks = List.unmodifiable(landmarks) {
    if (landmarks.length != 21) {
      throw ArgumentError.value(
        landmarks.length,
        'landmarks',
        'Expected exactly 21 landmarks.',
      );
    }
    if (!scaleHint.isFinite || scaleHint <= 0) {
      throw ArgumentError.value(
        scaleHint,
        'scaleHint',
        'Must be finite and > 0.',
      );
    }
  }

  /// Language-scoped sign id, e.g. `asl_sign_a` or `fsl_hello`.
  final String signId;

  /// Language the sign belongs to.
  final SignLanguage language;

  /// Exactly 21 landmarks, wrist first.
  final List<Landmark3D> landmarks;

  /// Wrist-to-middle-MCP distance in metres.
  final double scaleHint;

  /// Provenance of this calibration.
  final Provenance provenance;

  /// When the pose was captured.
  final DateTime capturedAt;

  /// Builds a pose from captured frames using their coordinate-wise
  /// median, so a single-frame outlier spike cannot skew the result.
  factory ReferencePose.fromCapturedFrames({
    required String signId,
    required SignLanguage language,
    required List<List<Landmark3D>> frames,
    DateTime? capturedAt,
    String? region,
  }) {
    if (frames.isEmpty) {
      throw ArgumentError.value(frames, 'frames', 'Must not be empty.');
    }

    final median = medianPose(frames);
    if (median.length != 21) {
      throw ArgumentError.value(
        median.length,
        'frames',
        'Expected exactly 21 landmarks per frame.',
      );
    }

    final wrist = median[0];
    final middleMcp = median[9];
    final dx = middleMcp.x - wrist.x;
    final dy = middleMcp.y - wrist.y;
    final dz = middleMcp.z - wrist.z;

    return ReferencePose(
      signId: signId,
      language: language,
      landmarks: median,
      scaleHint: math.sqrt(dx * dx + dy * dy + dz * dz),
      provenance: Provenance(
        kind: ContentProvenance.learnerCalibrated,
        region: region,
        note: 'Recorded on-device by the learner.',
      ),
      capturedAt: capturedAt ?? DateTime.now(),
    );
  }

  factory ReferencePose.fromJson(Map<String, dynamic> json) {
    final provenanceJson = json['provenance'] as Map<String, dynamic>;
    return ReferencePose(
      signId: json['signId'] as String,
      language: SignLanguage.values.byName(json['language'] as String),
      landmarks: (json['landmarks'] as List<dynamic>).map((entry) {
        final landmark = Map<String, dynamic>.from(entry as Map);
        return Landmark3D(
          (landmark['x'] as num).toDouble(),
          (landmark['y'] as num).toDouble(),
          (landmark['z'] as num).toDouble(),
        );
      }).toList(),
      scaleHint: (json['scaleHint'] as num).toDouble(),
      provenance: Provenance(
        kind: ContentProvenance.values.byName(
          provenanceJson['kind'] as String,
        ),
        source: provenanceJson['source'] as String?,
        region: provenanceJson['region'] as String?,
        note: provenanceJson['note'] as String?,
      ),
      capturedAt: DateTime.parse(json['capturedAt'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'signId': signId,
      'language': language.name,
      'landmarks': landmarks
          .map(
            (point) => <String, dynamic>{
              'x': point.x,
              'y': point.y,
              'z': point.z,
            },
          )
          .toList(),
      'scaleHint': scaleHint,
      'provenance': <String, dynamic>{
        'kind': provenance.kind.name,
        'source': provenance.source,
        'region': provenance.region,
        'note': provenance.note,
      },
      'capturedAt': capturedAt.toIso8601String(),
    };
  }
}
