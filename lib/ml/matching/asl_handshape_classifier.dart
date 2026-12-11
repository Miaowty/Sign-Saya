import 'dart:math' as math;

import '../hand_tracker.dart';
import 'match_result.dart';
import 'pose_matcher.dart';

/// Top predicted sign from [AslHandshapeClassifier.predictBest].
class HandshapePrediction {
  const HandshapePrediction({
    required this.signId,
    required this.score,
    required this.margin,
  });

  /// Canonical sign id (e.g. `'sign_a'`, `'sign_l'`, `'num_5'`, `'phrase_ily'`).
  final String signId;

  /// Form-similarity score in `[0.0, 1.0]`.
  final double score;

  /// Score gap between the best and second-best candidate.
  final double margin;
}

/// Pure-Dart 3D finger-geometry evaluator for static ASL handshapes.
///
/// Works directly on MediaPipe's 21 3D `worldLandmarks` with zero training
/// data or prior calibration, invariant to hand position, camera distance,
/// handedness, and hand tilt.
class AslHandshapeClassifier {
  const AslHandshapeClassifier({
    this.passThreshold = 0.75,
    this.shallowPassMargin = 0.10,
  });

  final double passThreshold;
  final double shallowPassMargin;

  static const Set<String> _supportedSlugs = {
    'sign_a',
    'sign_b',
    'sign_c',
    'sign_d',
    'sign_e',
    'sign_f',
    'sign_g',
    'sign_h',
    'sign_i',
    'sign_k',
    'sign_l',
    'sign_m',
    'sign_n',
    'sign_o',
    'sign_p',
    'sign_q',
    'sign_r',
    'sign_s',
    'sign_t',
    'sign_u',
    'sign_v',
    'sign_w',
    'sign_x',
    'sign_y',
    'num_0',
    'num_1',
    'num_2',
    'num_3',
    'num_4',
    'num_5',
    'phrase_ily',
  };

  /// Strips optional `asl_` prefix so both legacy (`sign_a`) and pack
  /// (`asl_sign_a`) IDs resolve identically.
  static String _normalizeSlug(String signId) {
    if (signId.startsWith('asl_')) {
      return signId.substring(4);
    }
    return signId;
  }

  /// Default non-overlapping candidate set for free-sign auto-detection so
  /// identical handshapes (e.g. `num_1` vs `sign_d`) don't tie with letters.
  static const List<String> autoDetectCandidates = [
    'sign_a',
    'sign_b',
    'sign_c',
    'sign_d',
    'sign_e',
    'sign_f',
    'sign_g',
    'sign_h',
    'sign_i',
    'sign_k',
    'sign_l',
    'sign_m',
    'sign_n',
    'sign_o',
    'sign_p',
    'sign_q',
    'sign_r',
    'sign_s',
    'sign_t',
    'sign_u',
    'sign_v',
    'sign_w',
    'sign_x',
    'sign_y',
    'num_3',
    'num_5',
    'phrase_ily',
  ];

  /// Returns `true` if [signId] has built-in 3D geometric rules.
  bool supportsSign(String signId) =>
      _supportedSlugs.contains(_normalizeSlug(signId));

  /// Returns the top [k] candidate predictions sorted by descending score,
  /// fusing built-in 3D geometric rules with any user-recorded multi-sample
  /// [customReferences] (taking the best score per sign across all samples).
  List<HandshapePrediction> predictTopK(
    List<Landmark3D> worldLandmarks, {
    List<Landmark2D>? imageLandmarks,
    Iterable<String> candidateIds = autoDetectCandidates,
    Map<String, List<List<Landmark3D>>>? customReferences,
    PoseMatcher poseMatcher = const PoseMatcher(),
    int k = 3,
    double minScore = 0.65,
  }) {
    if (worldLandmarks.length != 21 || k <= 0) return const [];

    final allIds = <String>{...candidateIds};
    if (customReferences != null) {
      allIds.addAll(customReferences.keys);
    }

    final scored = <({String id, double score})>[];
    for (final id in allIds) {
      var best = -1.0;

      final builtIn = evaluate(
        id,
        worldLandmarks,
        imageLandmarks: imageLandmarks,
      );
      if (builtIn != null && builtIn.score > best) {
        best = builtIn.score;
      }

      final refs = customReferences?[id];
      if (refs != null && refs.isNotEmpty) {
        try {
          final customMatch = poseMatcher.matchBest(worldLandmarks, refs);
          if (customMatch.score > best) {
            best = customMatch.score;
          }
        } on ArgumentError {
          // Skip malformed reference pose.
        }
      }

      if (best >= minScore) {
        scored.add((id: id, score: best));
      }
    }

    if (scored.isEmpty) return const [];
    scored.sort((a, b) => b.score.compareTo(a.score));

    final out = <HandshapePrediction>[];
    final count = math.min(k, scored.length);
    for (var i = 0; i < count; i++) {
      final nextScore = i + 1 < scored.length ? scored[i + 1].score : 0.0;
      out.add(
        HandshapePrediction(
          signId: scored[i].id,
          score: scored[i].score,
          margin: math.max(0.0, scored[i].score - nextScore),
        ),
      );
    }
    return out;
  }

  /// Automatically identifies the closest matching static ASL sign for
  /// [worldLandmarks] without requiring a pre-selected target sign.
  ///
  /// Returns `null` when no candidate meets [minScore].
  HandshapePrediction? predictBest(
    List<Landmark3D> worldLandmarks, {
    List<Landmark2D>? imageLandmarks,
    Iterable<String> candidateIds = autoDetectCandidates,
    Map<String, List<List<Landmark3D>>>? customReferences,
    PoseMatcher poseMatcher = const PoseMatcher(),
    double minScore = 0.78,
  }) {
    final top = predictTopK(
      worldLandmarks,
      imageLandmarks: imageLandmarks,
      candidateIds: candidateIds,
      customReferences: customReferences,
      poseMatcher: poseMatcher,
      k: 2,
      minScore: minScore,
    );
    return top.isEmpty ? null : top.first;
  }

  /// Evaluates [worldLandmarks] (21 MediaPipe 3D points) against the expected
  /// geometric handshape for [signId]. Optional [imageLandmarks] (normalized
  /// screen-space 0..1 where +y is down) enables downward-pointing signs (P, Q).
  MatchResult? evaluate(
    String signId,
    List<Landmark3D> worldLandmarks, {
    List<Landmark2D>? imageLandmarks,
  }) {
    if (worldLandmarks.length != 21) return null;
    final slug = _normalizeSlug(signId);
    if (!_supportedSlugs.contains(slug)) return null;

    final scale = _dist(worldLandmarks[0], worldLandmarks[9]);
    if (!scale.isFinite || scale <= 1e-6) return null;

    final f = _HandFeatures.extract(
      worldLandmarks,
      scale,
      imageLandmarks: imageLandmarks,
    );

    switch (slug) {
      case 'sign_a':
        return _scoreSign(
          thumbScore: _scoreThumbUprightSide(f),
          indexScore: _scoreCurled(f.indexExt),
          middleScore: _scoreCurled(f.middleExt),
          ringScore: _scoreCurled(f.ringExt),
          pinkyScore: _scoreCurled(f.pinkyExt),
          hints: {
            FingerGroup.thumb: 'Rest your thumb upright along the side of your index finger.',
            FingerGroup.index: 'Curl your index finger tightly into a fist.',
            FingerGroup.middle: 'Curl your middle finger tightly into a fist.',
            FingerGroup.ring: 'Curl your ring finger tightly into a fist.',
            FingerGroup.pinky: 'Curl your pinky finger tightly into a fist.',
          },
        );
      case 'sign_b':
      case 'num_4':
        return _scoreSign(
          thumbScore: _scoreTuckedThumb(f),
          indexScore: _scoreExtended(f.indexExt),
          middleScore: _scoreExtended(f.middleExt),
          ringScore: _scoreExtended(f.ringExt),
          pinkyScore: _scoreExtended(f.pinkyExt),
          hints: {
            FingerGroup.thumb: 'Tuck your thumb across your palm.',
            FingerGroup.index: 'Extend your index finger straight up.',
            FingerGroup.middle: 'Extend your middle finger straight up.',
            FingerGroup.ring: 'Extend your ring finger straight up.',
            FingerGroup.pinky: 'Extend your pinky finger straight up.',
          },
        );
      case 'sign_c':
        return _scoreSign(
          thumbScore: _scoreRange(f.thumbToIndexTip, 0.45, 1.35),
          indexScore: _scoreRange(f.indexExt, 0.30, 0.88),
          middleScore: _scoreRange(f.middleExt, 0.30, 0.88),
          ringScore: _scoreRange(f.ringExt, 0.30, 0.88),
          pinkyScore: _scoreRange(f.pinkyExt, 0.30, 0.88),
          hints: {
            FingerGroup.thumb: 'Curve your thumb opposite your fingers to form a C.',
            FingerGroup.index: 'Curve your index finger gently like a C.',
            FingerGroup.middle: 'Curve your middle finger gently like a C.',
            FingerGroup.ring: 'Curve your ring finger gently like a C.',
            FingerGroup.pinky: 'Curve your pinky finger gently like a C.',
          },
        );
      case 'sign_d':
      case 'num_1':
        final uprightPenalty = (f.isIndexSideways || f.isIndexDownward) ? 0.35 : 1.0;
        return _scoreSign(
          thumbScore: _scoreTuckedThumb(f),
          indexScore: _scoreExtended(f.indexExt) * uprightPenalty,
          middleScore: _scoreCurled(f.middleExt),
          ringScore: _scoreCurled(f.ringExt),
          pinkyScore: _scoreCurled(f.pinkyExt),
          hints: {
            FingerGroup.thumb: 'Bring your thumb in toward your curled middle finger.',
            FingerGroup.index: 'Point your index finger straight up.',
            FingerGroup.middle: 'Curl your middle finger down.',
            FingerGroup.ring: 'Curl your ring finger down.',
            FingerGroup.pinky: 'Curl your pinky finger down.',
          },
        );
      case 'sign_g':
        final sidewaysScore = f.isIndexSideways ? 1.0 : 0.25;
        return _scoreSign(
          thumbScore: _scoreExtended(f.thumbExt),
          indexScore: math.min(_scoreExtended(f.indexExt), sidewaysScore),
          middleScore: _scoreCurled(f.middleExt),
          ringScore: _scoreCurled(f.ringExt),
          pinkyScore: _scoreCurled(f.pinkyExt),
          hints: {
            FingerGroup.thumb: 'Hold your thumb parallel to your sideways index finger.',
            FingerGroup.index: 'Point your index finger horizontally to the side.',
            FingerGroup.middle: 'Curl your middle finger into your palm.',
            FingerGroup.ring: 'Curl your ring finger into your palm.',
            FingerGroup.pinky: 'Curl your pinky finger into your palm.',
          },
        );
      case 'sign_h':
        final sidewaysScore = f.isIndexSideways ? 1.0 : 0.25;
        final togetherScore = _scoreClose(f.indexMiddleSpread, maxGood: 0.42);
        return _scoreSign(
          thumbScore: _scoreTuckedThumb(f),
          indexScore: math.min(_scoreExtended(f.indexExt), sidewaysScore),
          middleScore: math.min(_scoreExtended(f.middleExt), togetherScore),
          ringScore: _scoreCurled(f.ringExt),
          pinkyScore: _scoreCurled(f.pinkyExt),
          hints: {
            FingerGroup.thumb: 'Tuck your thumb over your curled ring finger.',
            FingerGroup.index: 'Point your index and middle fingers sideways together.',
            FingerGroup.middle: 'Keep your middle finger pressed beside your index finger.',
            FingerGroup.ring: 'Curl your ring finger into your palm.',
            FingerGroup.pinky: 'Curl your pinky finger into your palm.',
          },
        );
      case 'sign_p':
        final downScore = f.isIndexDownward ? 1.0 : 0.20;
        return _scoreSign(
          thumbScore: _scoreThumbBetweenIndexMiddle(f),
          indexScore: math.min(_scoreExtended(f.indexExt), downScore),
          middleScore: math.min(_scoreExtended(f.middleExt), downScore),
          ringScore: _scoreCurled(f.ringExt),
          pinkyScore: _scoreCurled(f.pinkyExt),
          hints: {
            FingerGroup.thumb: 'Place your thumb between your downward index and middle fingers.',
            FingerGroup.index: 'Angle your hand so your index finger points downward.',
            FingerGroup.middle: 'Extend your middle finger downward.',
            FingerGroup.ring: 'Curl your ring finger down.',
            FingerGroup.pinky: 'Curl your pinky finger down.',
          },
        );
      case 'sign_q':
        final downScore = f.isIndexDownward ? 1.0 : 0.20;
        return _scoreSign(
          thumbScore: _scoreExtended(f.thumbExt),
          indexScore: math.min(_scoreExtended(f.indexExt), downScore),
          middleScore: _scoreCurled(f.middleExt),
          ringScore: _scoreCurled(f.ringExt),
          pinkyScore: _scoreCurled(f.pinkyExt),
          hints: {
            FingerGroup.thumb: 'Point your thumb downward beside your index finger.',
            FingerGroup.index: 'Point your index finger downward.',
            FingerGroup.middle: 'Curl your middle finger into your palm.',
            FingerGroup.ring: 'Curl your ring finger into your palm.',
            FingerGroup.pinky: 'Curl your pinky finger into your palm.',
          },
        );
      case 'sign_r':
        final uprightPenalty = (f.isIndexSideways || f.isIndexDownward) ? 0.35 : 1.0;
        final crossedScore = _scoreClose(f.indexMiddleSpread, maxGood: 0.20);
        return _scoreSign(
          thumbScore: _scoreThumbLowTucked(f),
          indexScore: math.min(_scoreExtended(f.indexExt), crossedScore) * uprightPenalty,
          middleScore: math.min(_scoreExtended(f.middleExt), crossedScore) * uprightPenalty,
          ringScore: _scoreCurled(f.ringExt),
          pinkyScore: _scoreCurled(f.pinkyExt),
          hints: {
            FingerGroup.thumb: 'Tuck your thumb over your curled ring finger.',
            FingerGroup.index: 'Cross your middle finger tightly over your index finger.',
            FingerGroup.middle: 'Cross your middle finger tightly over your index finger.',
            FingerGroup.ring: 'Curl your ring finger down.',
            FingerGroup.pinky: 'Curl your pinky finger down.',
          },
        );
      case 'sign_x':
        final hookedIndex = _scoreRange(f.indexExt, 0.35, 0.72);
        return _scoreSign(
          thumbScore: _scoreTuckedThumb(f),
          indexScore: hookedIndex,
          middleScore: _scoreCurled(f.middleExt),
          ringScore: _scoreCurled(f.ringExt),
          pinkyScore: _scoreCurled(f.pinkyExt),
          hints: {
            FingerGroup.thumb: 'Tuck your thumb against your curled fingers.',
            FingerGroup.index: 'Bend your index finger into a hook shape.',
            FingerGroup.middle: 'Curl your middle finger tightly into your palm.',
            FingerGroup.ring: 'Curl your ring finger tightly into your palm.',
            FingerGroup.pinky: 'Curl your pinky finger tightly into your palm.',
          },
        );
      case 'sign_e':
        // Claw-curled fingers resting on top of the thumb tucked low across the palm.
        final thumbUnderTips = _scoreClose(f.thumbToMiddleTip, maxGood: 0.52);
        return _scoreSign(
          thumbScore: math.min(_scoreTuckedThumb(f), thumbUnderTips),
          indexScore: _scoreRange(f.indexExt, 0.22, 0.62),
          middleScore: _scoreRange(f.middleExt, 0.22, 0.62),
          ringScore: _scoreRange(f.ringExt, 0.22, 0.62),
          pinkyScore: _scoreRange(f.pinkyExt, 0.22, 0.62),
          hints: {
            FingerGroup.thumb: 'Tuck your thumb across your palm under your fingertips.',
            FingerGroup.index: 'Curl your index fingertip down onto your thumb.',
            FingerGroup.middle: 'Curl your middle fingertip down onto your thumb.',
            FingerGroup.ring: 'Curl your ring fingertip down onto your thumb.',
            FingerGroup.pinky: 'Curl your pinky fingertip down onto your thumb.',
          },
        );
      case 'sign_s':
        // Tight fist with thumb wrapped across the front of the curled fingers.
        final thumbFront = _scoreClose(f.thumbToMiddlePip, maxGood: 0.55);
        return _scoreSign(
          thumbScore: math.min(_scoreTuckedThumb(f), thumbFront),
          indexScore: _scoreCurled(f.indexExt),
          middleScore: _scoreCurled(f.middleExt),
          ringScore: _scoreCurled(f.ringExt),
          pinkyScore: _scoreCurled(f.pinkyExt),
          hints: {
            FingerGroup.thumb: 'Wrap your thumb across the front of your curled fingers.',
            FingerGroup.index: 'Curl your index finger tightly into a fist.',
            FingerGroup.middle: 'Curl your middle finger tightly into a fist.',
            FingerGroup.ring: 'Curl your ring finger tightly into a fist.',
            FingerGroup.pinky: 'Curl your pinky finger tightly into a fist.',
          },
        );
      case 'sign_f':
        return _scoreSign(
          thumbScore: _scoreClose(f.thumbToIndexTip, maxGood: 0.45),
          indexScore: _scoreClose(f.thumbToIndexTip, maxGood: 0.45),
          middleScore: _scoreExtended(f.middleExt),
          ringScore: _scoreExtended(f.ringExt),
          pinkyScore: _scoreExtended(f.pinkyExt),
          hints: {
            FingerGroup.thumb: 'Pinch your thumb tip to your index fingertip.',
            FingerGroup.index: 'Touch your index fingertip to your thumb tip.',
            FingerGroup.middle: 'Extend your middle finger straight up.',
            FingerGroup.ring: 'Extend your ring finger straight up.',
            FingerGroup.pinky: 'Extend your pinky finger straight up.',
          },
        );
      case 'sign_i':
        return _scoreSign(
          thumbScore: _scoreTuckedThumb(f),
          indexScore: _scoreCurled(f.indexExt),
          middleScore: _scoreCurled(f.middleExt),
          ringScore: _scoreCurled(f.ringExt),
          pinkyScore: _scoreExtended(f.pinkyExt),
          hints: {
            FingerGroup.thumb: 'Tuck your thumb across your curled fingers.',
            FingerGroup.index: 'Curl your index finger into your palm.',
            FingerGroup.middle: 'Curl your middle finger into your palm.',
            FingerGroup.ring: 'Curl your ring finger into your palm.',
            FingerGroup.pinky: 'Extend your pinky finger straight up.',
          },
        );
      case 'sign_k':
        final uprightPenalty = f.isIndexDownward ? 0.30 : 1.0;
        return _scoreSign(
          thumbScore: _scoreThumbBetweenIndexMiddle(f),
          indexScore: _scoreExtended(f.indexExt) * uprightPenalty,
          middleScore: _scoreExtended(f.middleExt) * uprightPenalty,
          ringScore: _scoreCurled(f.ringExt),
          pinkyScore: _scoreCurled(f.pinkyExt),
          hints: {
            FingerGroup.thumb: 'Place your thumb up between your index and middle fingers.',
            FingerGroup.index: 'Extend your index finger straight up.',
            FingerGroup.middle: 'Extend your middle finger up.',
            FingerGroup.ring: 'Curl your ring finger down.',
            FingerGroup.pinky: 'Curl your pinky finger down.',
          },
        );
      case 'sign_v':
      case 'num_2':
        final uprightPenalty = (f.isIndexSideways || f.isIndexDownward) ? 0.35 : 1.0;
        final spreadScore = _scoreSpread(f.indexMiddleSpread, minGood: 0.42);
        return _scoreSign(
          thumbScore: _scoreThumbLowTucked(f),
          indexScore: math.min(_scoreExtended(f.indexExt), spreadScore) * uprightPenalty,
          middleScore: math.min(_scoreExtended(f.middleExt), spreadScore) * uprightPenalty,
          ringScore: _scoreCurled(f.ringExt),
          pinkyScore: _scoreCurled(f.pinkyExt),
          hints: {
            FingerGroup.thumb: 'Hold your thumb down over your curled ring finger.',
            FingerGroup.index: 'Extend and spread your index finger into a V.',
            FingerGroup.middle: 'Extend and spread your middle finger into a V.',
            FingerGroup.ring: 'Curl your ring finger down.',
            FingerGroup.pinky: 'Curl your pinky finger down.',
          },
        );
      case 'sign_u':
        final uprightPenalty = (f.isIndexSideways || f.isIndexDownward) ? 0.35 : 1.0;
        final togetherScore = _scoreRange(f.indexMiddleSpread, 0.18, 0.40);
        return _scoreSign(
          thumbScore: _scoreThumbLowTucked(f),
          indexScore: math.min(_scoreExtended(f.indexExt), togetherScore) * uprightPenalty,
          middleScore: math.min(_scoreExtended(f.middleExt), togetherScore) * uprightPenalty,
          ringScore: _scoreCurled(f.ringExt),
          pinkyScore: _scoreCurled(f.pinkyExt),
          hints: {
            FingerGroup.thumb: 'Tuck your thumb down over your curled ring finger.',
            FingerGroup.index: 'Keep your index and middle fingers straight and together.',
            FingerGroup.middle: 'Keep your middle finger pressed beside your index finger.',
            FingerGroup.ring: 'Curl your ring finger down.',
            FingerGroup.pinky: 'Curl your pinky finger down.',
          },
        );
      case 'sign_m':
        // Three fingers (index, middle, ring) folded over tucked thumb near ring/pinky.
        final thumbUnderThree = _scoreClose(f.thumbToRingPip, maxGood: 0.42);
        return _scoreSign(
          thumbScore: math.min(_scoreTuckedThumb(f), thumbUnderThree),
          indexScore: _scoreCurled(f.indexExt),
          middleScore: _scoreCurled(f.middleExt),
          ringScore: _scoreCurled(f.ringExt),
          pinkyScore: _scoreCurled(f.pinkyExt),
          hints: {
            FingerGroup.thumb: 'Tuck your thumb under your index, middle, and ring fingers.',
            FingerGroup.index: 'Fold your index finger over your thumb.',
            FingerGroup.middle: 'Fold your middle finger over your thumb.',
            FingerGroup.ring: 'Fold your ring finger over your thumb.',
            FingerGroup.pinky: 'Curl your pinky finger tightly.',
          },
        );
      case 'sign_n':
        // Two fingers (index, middle) folded over tucked thumb between middle & ring.
        final thumbUnderTwo = _scoreClose(f.thumbToMiddlePip, maxGood: 0.40);
        return _scoreSign(
          thumbScore: math.min(_scoreTuckedThumb(f), thumbUnderTwo),
          indexScore: _scoreCurled(f.indexExt),
          middleScore: _scoreCurled(f.middleExt),
          ringScore: _scoreCurled(f.ringExt),
          pinkyScore: _scoreCurled(f.pinkyExt),
          hints: {
            FingerGroup.thumb: 'Tuck your thumb under your index and middle fingers.',
            FingerGroup.index: 'Fold your index finger over your thumb.',
            FingerGroup.middle: 'Fold your middle finger over your thumb.',
            FingerGroup.ring: 'Curl your ring finger down.',
            FingerGroup.pinky: 'Curl your pinky finger down.',
          },
        );
      case 'sign_t':
        // One finger (index) folded over tucked thumb peeking between index & middle.
        final thumbUnderOne = _scoreClose(f.thumbToIndexPip, maxGood: 0.42);
        return _scoreSign(
          thumbScore: math.min(_scoreTuckedThumb(f), thumbUnderOne),
          indexScore: _scoreCurled(f.indexExt),
          middleScore: _scoreCurled(f.middleExt),
          ringScore: _scoreCurled(f.ringExt),
          pinkyScore: _scoreCurled(f.pinkyExt),
          hints: {
            FingerGroup.thumb: 'Tuck your thumb between your index and middle fingers.',
            FingerGroup.index: 'Fold your index finger over your thumb.',
            FingerGroup.middle: 'Curl your middle finger down.',
            FingerGroup.ring: 'Curl your ring finger down.',
            FingerGroup.pinky: 'Curl your pinky finger down.',
          },
        );
      case 'sign_l':
        return _scoreSign(
          thumbScore: _scoreThumbExtendedOut(f),
          indexScore: _scoreExtended(f.indexExt),
          middleScore: _scoreCurled(f.middleExt),
          ringScore: _scoreCurled(f.ringExt),
          pinkyScore: _scoreCurled(f.pinkyExt),
          hints: {
            FingerGroup.thumb: 'Extend your thumb out to the side to form an L.',
            FingerGroup.index: 'Point your index finger straight up.',
            FingerGroup.middle: 'Curl your middle finger into your palm.',
            FingerGroup.ring: 'Curl your ring finger into your palm.',
            FingerGroup.pinky: 'Curl your pinky finger into your palm.',
          },
        );
      case 'sign_o':
      case 'num_0':
        return _scoreSign(
          thumbScore: _scoreClose(f.thumbToIndexTip, maxGood: 0.55),
          indexScore: _scoreRange(f.indexExt, 0.20, 0.80),
          middleScore: _scoreRange(f.middleExt, 0.20, 0.80),
          ringScore: _scoreRange(f.ringExt, 0.20, 0.80),
          pinkyScore: _scoreRange(f.pinkyExt, 0.20, 0.80),
          hints: {
            FingerGroup.thumb: 'Touch your thumb tip to your fingertips to form an O.',
            FingerGroup.index: 'Curve your index finger to meet your thumb.',
            FingerGroup.middle: 'Curve your middle finger into an O shape.',
            FingerGroup.ring: 'Curve your ring finger into an O shape.',
            FingerGroup.pinky: 'Curve your pinky finger into an O shape.',
          },
        );
      case 'sign_w':
        return _scoreSign(
          thumbScore: _scoreTuckedThumb(f),
          indexScore: _scoreExtended(f.indexExt),
          middleScore: _scoreExtended(f.middleExt),
          ringScore: _scoreExtended(f.ringExt),
          pinkyScore: _scoreCurled(f.pinkyExt),
          hints: {
            FingerGroup.thumb: 'Hold your thumb over your curled pinky.',
            FingerGroup.index: 'Extend your index finger straight up.',
            FingerGroup.middle: 'Extend your middle finger straight up.',
            FingerGroup.ring: 'Extend your ring finger straight up.',
            FingerGroup.pinky: 'Curl your pinky finger down.',
          },
        );
      case 'sign_y':
        return _scoreSign(
          thumbScore: _scoreThumbExtendedOut(f),
          indexScore: _scoreCurled(f.indexExt),
          middleScore: _scoreCurled(f.middleExt),
          ringScore: _scoreCurled(f.ringExt),
          pinkyScore: _scoreExtended(f.pinkyExt),
          hints: {
            FingerGroup.thumb: 'Extend your thumb out to the side.',
            FingerGroup.index: 'Curl your index finger down.',
            FingerGroup.middle: 'Curl your middle finger down.',
            FingerGroup.ring: 'Curl your ring finger down.',
            FingerGroup.pinky: 'Extend your pinky finger out.',
          },
        );
      case 'num_3':
        return _scoreSign(
          thumbScore: _scoreThumbExtendedOut(f),
          indexScore: _scoreExtended(f.indexExt),
          middleScore: _scoreExtended(f.middleExt),
          ringScore: _scoreCurled(f.ringExt),
          pinkyScore: _scoreCurled(f.pinkyExt),
          hints: {
            FingerGroup.thumb: 'Extend your thumb out.',
            FingerGroup.index: 'Extend your index finger straight up.',
            FingerGroup.middle: 'Extend your middle finger straight up.',
            FingerGroup.ring: 'Curl your ring finger down.',
            FingerGroup.pinky: 'Curl your pinky finger down.',
          },
        );
      case 'num_5':
        return _scoreSign(
          thumbScore: _scoreThumbExtendedOut(f),
          indexScore: _scoreExtended(f.indexExt),
          middleScore: _scoreExtended(f.middleExt),
          ringScore: _scoreExtended(f.ringExt),
          pinkyScore: _scoreExtended(f.pinkyExt),
          hints: {
            FingerGroup.thumb: 'Spread your thumb out.',
            FingerGroup.index: 'Extend your index finger straight.',
            FingerGroup.middle: 'Extend your middle finger straight.',
            FingerGroup.ring: 'Extend your ring finger straight.',
            FingerGroup.pinky: 'Extend your pinky finger straight.',
          },
        );
      case 'phrase_ily':
        return _scoreSign(
          thumbScore: _scoreThumbExtendedOut(f),
          indexScore: _scoreExtended(f.indexExt),
          middleScore: _scoreCurled(f.middleExt),
          ringScore: _scoreCurled(f.ringExt),
          pinkyScore: _scoreExtended(f.pinkyExt),
          hints: {
            FingerGroup.thumb: 'Extend your thumb out.',
            FingerGroup.index: 'Extend your index finger straight up.',
            FingerGroup.middle: 'Curl your middle finger down.',
            FingerGroup.ring: 'Curl your ring finger down.',
            FingerGroup.pinky: 'Extend your pinky finger straight up.',
          },
        );
      default:
        return null;
    }
  }

  MatchResult _scoreSign({
    required double thumbScore,
    required double indexScore,
    required double middleScore,
    required double ringScore,
    required double pinkyScore,
    required Map<FingerGroup, String> hints,
  }) {
    final perFinger = <FingerGroup, double>{
      FingerGroup.thumb: _clamp01(thumbScore),
      FingerGroup.index: _clamp01(indexScore),
      FingerGroup.middle: _clamp01(middleScore),
      FingerGroup.ring: _clamp01(ringScore),
      FingerGroup.pinky: _clamp01(pinkyScore),
    };

    final meanScore =
        (perFinger[FingerGroup.thumb]! +
            perFinger[FingerGroup.index]! +
            perFinger[FingerGroup.middle]! +
            perFinger[FingerGroup.ring]! +
            perFinger[FingerGroup.pinky]!) /
        5.0;
    final minFingerScore = perFinger.values.reduce(math.min);
    // Blend mean with worst finger so a single clearly-wrong finger prevents
    // false positives (e.g. num_5 matching when 1-2 fingers are curled).
    final score = _clamp01(meanScore * 0.65 + minFingerScore * 0.35);
    final passed = score >= passThreshold;
    final isShallowPass =
        passed && score < passThreshold + shallowPassMargin;

    final feedbackHints = <String>[];
    for (final group in FingerGroup.values) {
      if (perFinger[group]! < passThreshold) {
        final hint = hints[group];
        if (hint != null) feedbackHints.add(hint);
      }
    }

    return MatchResult(
      score: score,
      passed: passed,
      isShallowPass: isShallowPass,
      perFingerScores: Map<FingerGroup, double>.unmodifiable(perFinger),
      feedbackHints: List<String>.unmodifiable(feedbackHints),
    );
  }

  // Smooth scoring curves in [0.0, 1.0].
  static double _scoreExtended(double ext) {
    if (ext >= 0.68) return 1.0;
    if (ext <= 0.25) return 0.15;
    return 0.15 + 0.85 * ((ext - 0.25) / (0.68 - 0.25));
  }

  static double _scoreCurled(double ext) {
    if (ext <= 0.38) return 1.0;
    if (ext >= 0.80) return 0.15;
    return 0.15 + 0.85 * ((0.80 - ext) / (0.80 - 0.38));
  }

  static double _scoreRange(double value, double low, double high) {
    if (value >= low && value <= high) return 1.0;
    final dist = value < low ? (low - value) : (value - high);
    return _clamp01(1.0 - dist * 2.2);
  }

  static double _scoreClose(double dist, {required double maxGood}) {
    if (dist <= maxGood) return 1.0;
    return _clamp01(1.0 - (dist - maxGood) * 1.8);
  }

  static double _scoreSpread(double dist, {required double minGood}) {
    if (dist >= minGood) return 1.0;
    return _clamp01(dist / minGood);
  }

  static double _scoreThumbUprightSide(_HandFeatures f) {
    // For Letter A: thumb is straight, NOT tucked across the palm (away from
    // pinky MCP), and rests alongside the index finger rather than stuck far out.
    final extScore = _scoreExtended(f.thumbExt);
    final notTucked = _scoreSpread(f.thumbToPinkyMcp, minGood: 0.90);
    final sideScore = _scoreClose(f.thumbToIndexPip, maxGood: 0.85);
    return (extScore * 0.45) + (notTucked * 0.30) + (sideScore * 0.25);
  }

  static double _scoreThumbExtendedOut(_HandFeatures f) {
    final extScore = _scoreExtended(f.thumbExt);
    final awayScore = _scoreSpread(f.thumbToPinkyMcp, minGood: 0.85);
    return (extScore * 0.5) + (awayScore * 0.5);
  }

  static double _scoreThumbBetweenIndexMiddle(_HandFeatures f) {
    // Letter K: thumb tip pushed up against the middle finger's PIP joint.
    final nearMiddlePip = _scoreClose(f.thumbToMiddlePip, maxGood: 0.45);
    final extScore = _scoreExtended(f.thumbExt);
    return (nearMiddlePip * 0.65) + (extScore * 0.35);
  }

  static double _scoreThumbLowTucked(_HandFeatures f) {
    // U and V: thumb tucked lower across ring/pinky, away from middle PIP.
    final tucked = _scoreTuckedThumb(f);
    final notUpAtK = f.thumbToMiddlePip >= 0.48
        ? 1.0
        : _clamp01(f.thumbToMiddlePip / 0.48);
    return (tucked * 0.55) + (notUpAtK * 0.45);
  }

  static double _scoreTuckedThumb(_HandFeatures f) {
    // Tucked thumb (B, S, E, I, D, etc.): thumb tip sits across the palm/middle
    // finger rather than sticking straight up beside the index or out sideways.
    final acrossPalm = f.thumbToPinkyMcp <= 0.85
        ? 1.0
        : _clamp01(1.0 - (f.thumbToPinkyMcp - 0.85) * 1.6);
    final nearMiddle = f.thumbToMiddlePip <= 0.65
        ? 1.0
        : _clamp01(1.0 - (f.thumbToMiddlePip - 0.65) * 1.5);
    return (acrossPalm * 0.55) + (nearMiddle * 0.45);
  }

  static double _clamp01(double v) => v < 0 ? 0 : (v > 1 ? 1 : v);

  static double _dist(Landmark3D a, Landmark3D b) {
    final dx = a.x - b.x;
    final dy = a.y - b.y;
    final dz = a.z - b.z;
    return math.sqrt(dx * dx + dy * dy + dz * dz);
  }
}

class _HandFeatures {
  const _HandFeatures({
    required this.thumbExt,
    required this.indexExt,
    required this.middleExt,
    required this.ringExt,
    required this.pinkyExt,
    required this.thumbToIndexTip,
    required this.thumbToIndexPip,
    required this.thumbToMiddlePip,
    required this.thumbToMiddleTip,
    required this.thumbToRingPip,
    required this.thumbToPinkyMcp,
    required this.indexMiddleSpread,
    required this.isIndexSideways,
    required this.isIndexDownward,
  });

  final double thumbExt;
  final double indexExt;
  final double middleExt;
  final double ringExt;
  final double pinkyExt;
  final double thumbToIndexTip;
  final double thumbToIndexPip;
  final double thumbToMiddlePip;
  final double thumbToMiddleTip;
  final double thumbToRingPip;
  final double thumbToPinkyMcp;
  final double indexMiddleSpread;
  final bool isIndexSideways;
  final bool isIndexDownward;

  factory _HandFeatures.extract(
    List<Landmark3D> pts,
    double scale, {
    List<Landmark2D>? imageLandmarks,
  }) {
    final bool sideways;
    final bool downward;
    if (imageLandmarks != null && imageLandmarks.length == 21) {
      final dx = (imageLandmarks[8].x - imageLandmarks[5].x).abs();
      final dy = imageLandmarks[8].y - imageLandmarks[5].y; // +y is down
      sideways = dx > dy.abs() * 1.15 && dx > 0.05;
      downward = dy > 0.06 && dy > dx * 0.9;
    } else {
      final dx = (pts[8].x - pts[5].x).abs();
      final dy = (pts[8].y - pts[5].y).abs();
      sideways = dx > dy * 1.15;
      downward = false;
    }

    return _HandFeatures(
      thumbExt: _thumbExtension(pts, scale),
      indexExt: _fingerExtension(pts, 5, 6, 7, 8),
      middleExt: _fingerExtension(pts, 9, 10, 11, 12),
      ringExt: _fingerExtension(pts, 13, 14, 15, 16),
      pinkyExt: _fingerExtension(pts, 17, 18, 19, 20),
      thumbToIndexTip: _dist(pts[4], pts[8]) / scale,
      thumbToIndexPip: _dist(pts[4], pts[6]) / scale,
      thumbToMiddlePip: _dist(pts[4], pts[10]) / scale,
      thumbToMiddleTip: _dist(pts[4], pts[12]) / scale,
      thumbToRingPip: _dist(pts[4], pts[14]) / scale,
      thumbToPinkyMcp: _dist(pts[4], pts[17]) / scale,
      indexMiddleSpread: _dist(pts[8], pts[12]) / scale,
      isIndexSideways: sideways,
      isIndexDownward: downward,
    );
  }

  /// Measures thumb extension from bone straightness + distance from palm.
  static double _thumbExtension(List<Landmark3D> pts, double scale) {
    final seg1 = _dist(pts[1], pts[2]);
    final seg2 = _dist(pts[2], pts[3]);
    final seg3 = _dist(pts[3], pts[4]);
    final chain = seg1 + seg2 + seg3;
    if (chain <= 1e-9) return 0.0;
    final chord = _dist(pts[1], pts[4]);
    final straightness = ((chord / chain) - 0.60) / (0.95 - 0.60);
    return straightness.clamp(0.0, 1.0);
  }

  /// Combines wrist-to-tip / wrist-to-PIP ratio (robust on real MediaPipe 3D
  /// fists where curled fingertips fold closer to the wrist than the PIP joint)
  /// with bone straightness into a [0, 1] extension score.
  static double _fingerExtension(
    List<Landmark3D> pts,
    int mcp,
    int pip,
    int dip,
    int tip,
  ) {
    final wristToTip = _dist(pts[0], pts[tip]);
    final wristToPip = _dist(pts[0], pts[pip]);
    if (wristToPip <= 1e-9) return 0.0;

    // Real hand: curled fist ratio ~= 0.60..0.95; straight finger ~= 1.30..1.55.
    final radialExt = ((wristToTip / wristToPip) - 0.92) / (1.32 - 0.92);

    final seg1 = _dist(pts[mcp], pts[pip]);
    final seg2 = _dist(pts[pip], pts[dip]);
    final seg3 = _dist(pts[dip], pts[tip]);
    final chain = seg1 + seg2 + seg3;
    final chordExt = chain > 1e-9
        ? (((_dist(pts[mcp], pts[tip]) / chain) - 0.55) / (0.95 - 0.55))
        : 0.0;

    return ((radialExt.clamp(0.0, 1.0) * 0.70) +
            (chordExt.clamp(0.0, 1.0) * 0.30))
        .clamp(0.0, 1.0);
  }

  static double _dist(Landmark3D a, Landmark3D b) {
    final dx = a.x - b.x;
    final dy = a.y - b.y;
    final dz = a.z - b.z;
    return math.sqrt(dx * dx + dy * dy + dz * dz);
  }
}
