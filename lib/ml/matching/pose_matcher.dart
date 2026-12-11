import 'dart:math' as math;

import '../hand_tracker.dart';
import 'landmark_normalizer.dart';
import 'match_result.dart';

class PoseMatcher {
  final double passThreshold;
  final double shallowPassMargin;
  final double decay;

  const PoseMatcher({
    this.passThreshold = 0.75,
    this.shallowPassMargin = 0.10,
    this.decay = 2.5,
  });

  MatchResult call(List<Landmark3D> observed, List<Landmark3D> reference) {
    return match(observed, reference);
  }

  MatchResult compare(List<Landmark3D> observed, List<Landmark3D> reference) {
    return match(observed, reference);
  }

  /// Evaluates [observed] against multiple reference [references] for the same
  /// sign and returns the highest-scoring [MatchResult] (best-of-N template
  /// matching across recorded angles/variations).
  MatchResult matchBest(
    List<Landmark3D> observed,
    List<List<Landmark3D>> references,
  ) {
    if (references.isEmpty) {
      throw ArgumentError.value(references, 'references', 'Must not be empty.');
    }
    MatchResult? best;
    for (final ref in references) {
      final candidate = match(observed, ref);
      if (best == null || candidate.score > best.score) {
        best = candidate;
      }
    }
    return best!;
  }

  static List<Landmark3D> medianPose(List<List<Landmark3D>> frames) {
    return _computeMedianPose(frames);
  }

  MatchResult match(List<Landmark3D> observed, List<Landmark3D> reference) {
    _validateParameters();

    // LandmarkNormalizer throws ArgumentError unless both poses have
    // exactly 21 finite landmarks with a non-degenerate scale.
    final normalizer = LandmarkNormalizer();
    final normalizedObserved = _alignToPalmFrame(normalizer.normalize(observed));
    final normalizedReference = _alignToPalmFrame(
      normalizer.normalize(reference),
    );

    final distances = List<double>.generate(21, (index) {
      final a = normalizedObserved[index];
      final b = normalizedReference[index];
      final dx = a.x - b.x;
      final dy = a.y - b.y;
      final dz = a.z - b.z;
      return math.sqrt(dx * dx + dy * dy + dz * dz);
    }, growable: false);

    final weightedDistance = _weightedMean(distances, _weights);
    final score = _clamp01(math.exp(-decay * weightedDistance));

    final perFingerScores = <FingerGroup, double>{};
    for (final entry in _fingerIndices.entries) {
      final groupDistances = <double>[];
      final groupWeights = <double>[];
      for (final index in entry.value) {
        groupDistances.add(distances[index]);
        groupWeights.add(_weights[index]);
      }
      final fingerDistance = _weightedMean(groupDistances, groupWeights);
      perFingerScores[entry.key] = _clamp01(math.exp(-decay * fingerDistance));
    }

    final passed = score >= passThreshold;
    final isShallowPass =
        score >= passThreshold && score < passThreshold + shallowPassMargin;

    final feedbackHints = <String>[];
    for (final group in FingerGroup.values) {
      final fingerScore = perFingerScores[group]!;
      if (fingerScore < passThreshold) {
        feedbackHints.add(
          'Adjust your ${_fingerName(group)} finger position to match '
          'the reference.',
        );
      }
    }

    return MatchResult(
      score: score,
      passed: passed,
      isShallowPass: isShallowPass,
      perFingerScores: Map<FingerGroup, double>.unmodifiable(perFingerScores),
      feedbackHints: List<String>.unmodifiable(feedbackHints),
    );
  }

  void _validateParameters() {
    if (!passThreshold.isFinite || passThreshold < 0 || passThreshold > 1) {
      throw ArgumentError.value(
        passThreshold,
        'passThreshold',
        'Must be finite and in [0, 1].',
      );
    }
    if (!shallowPassMargin.isFinite || shallowPassMargin < 0) {
      throw ArgumentError.value(
        shallowPassMargin,
        'shallowPassMargin',
        'Must be finite and >= 0.',
      );
    }
    if (!decay.isFinite || decay <= 0) {
      throw ArgumentError.value(decay, 'decay', 'Must be finite and > 0.');
    }
  }

  static double _clamp01(double value) {
    if (value < 0) {
      return 0;
    }
    if (value > 1) {
      return 1;
    }
    return value;
  }

  /// Projects a wrist-centered, scale-normalized 21-point hand into its own
  /// intrinsic palm frame (up = wrist->middle MCP, across = index MCP->pinky
  /// MCP orthogonalized, normal = across x up) so hand tilt/rotation does not
  /// penalize an otherwise correct handshape.
  static List<Landmark3D> _alignToPalmFrame(List<Landmark3D> pts) {
    final upRaw = pts[9]; // wrist is (0,0,0)
    final upLen = _norm(upRaw);
    if (upLen <= 1e-9) return pts;
    final up = _div(upRaw, upLen);

    final acrossRaw = Landmark3D(
      pts[17].x - pts[5].x,
      pts[17].y - pts[5].y,
      pts[17].z - pts[5].z,
    );
    final proj = _dot(acrossRaw, up);
    final acrossOrtho = Landmark3D(
      acrossRaw.x - proj * up.x,
      acrossRaw.y - proj * up.y,
      acrossRaw.z - proj * up.z,
    );
    final acrossLen = _norm(acrossOrtho);
    if (acrossLen <= 1e-9) return pts;
    final across = _div(acrossOrtho, acrossLen);

    final normal = _cross(across, up);
    return List<Landmark3D>.generate(pts.length, (i) {
      final p = pts[i];
      return Landmark3D(
        _dot(p, across),
        _dot(p, up),
        _dot(p, normal),
      );
    }, growable: false);
  }

  static double _dot(Landmark3D a, Landmark3D b) =>
      a.x * b.x + a.y * b.y + a.z * b.z;

  static double _norm(Landmark3D v) => math.sqrt(_dot(v, v));

  static Landmark3D _div(Landmark3D v, double s) =>
      Landmark3D(v.x / s, v.y / s, v.z / s);

  static Landmark3D _cross(Landmark3D a, Landmark3D b) => Landmark3D(
    a.y * b.z - a.z * b.y,
    a.z * b.x - a.x * b.z,
    a.x * b.y - a.y * b.x,
  );

  static double _weightedMean(List<double> values, List<double> weights) {
    var weightedSum = 0.0;
    var totalWeight = 0.0;
    for (var i = 0; i < values.length; i++) {
      weightedSum += values[i] * weights[i];
      totalWeight += weights[i];
    }
    return weightedSum / totalWeight;
  }

  static String _fingerName(FingerGroup group) => group.name;

  // Index 0: wrist = 0.5; tips (4, 8, 12, 16, 20) = 2.0;
  // PIP (6, 10, 14, 18), MCP (5, 9, 13, 17) and thumb MCP (2) = 1.5;
  // all others (1, 3, 7, 11, 15, 19) = 1.0.
  static const List<double> _weights = <double>[
    0.5, // 0 wrist
    1.0, // 1 thumb_cmc
    1.5, // 2 thumb_mcp
    1.0, // 3 thumb_ip
    2.0, // 4 thumb_tip
    1.5, // 5 index_mcp
    1.5, // 6 index_pip
    1.0, // 7 index_dip
    2.0, // 8 index_tip
    1.5, // 9 middle_mcp
    1.5, // 10 middle_pip
    1.0, // 11 middle_dip
    2.0, // 12 middle_tip
    1.5, // 13 ring_mcp
    1.5, // 14 ring_pip
    1.0, // 15 ring_dip
    2.0, // 16 ring_tip
    1.5, // 17 pinky_mcp
    1.5, // 18 pinky_pip
    1.0, // 19 pinky_dip
    2.0, // 20 pinky_tip
  ];

  static const Map<FingerGroup, List<int>> _fingerIndices =
      <FingerGroup, List<int>>{
        FingerGroup.thumb: <int>[1, 2, 3, 4],
        FingerGroup.index: <int>[5, 6, 7, 8],
        FingerGroup.middle: <int>[9, 10, 11, 12],
        FingerGroup.ring: <int>[13, 14, 15, 16],
        FingerGroup.pinky: <int>[17, 18, 19, 20],
      };
}

List<Landmark3D> medianPose(List<List<Landmark3D>> frames) {
  return _computeMedianPose(frames);
}

List<Landmark3D> _computeMedianPose(List<List<Landmark3D>> frames) {
  if (frames.isEmpty) {
    throw ArgumentError.value(frames, 'frames', 'Must not be empty.');
  }

  final length = frames.first.length;
  if (length == 0) {
    throw ArgumentError.value(
      frames.first,
      'frames',
      'Frames must not be empty.',
    );
  }

  for (final frame in frames) {
    if (frame.isEmpty) {
      throw ArgumentError.value(frame, 'frames', 'Frames must not be empty.');
    }
    if (frame.length != length) {
      throw ArgumentError.value(
        frame.length,
        'frames',
        'All frames must have the same length.',
      );
    }
  }

  return List<Landmark3D>.generate(length, (index) {
    final xs = frames.map((frame) => frame[index].x).toList()..sort();
    final ys = frames.map((frame) => frame[index].y).toList()..sort();
    final zs = frames.map((frame) => frame[index].z).toList()..sort();
    return Landmark3D(
      _medianOfSorted(xs),
      _medianOfSorted(ys),
      _medianOfSorted(zs),
    );
  }, growable: false);
}

double _medianOfSorted(List<double> sortedValues) {
  final middle = sortedValues.length ~/ 2;
  if (sortedValues.length.isOdd) {
    return sortedValues[middle];
  }
  return (sortedValues[middle - 1] + sortedValues[middle]) / 2;
}
