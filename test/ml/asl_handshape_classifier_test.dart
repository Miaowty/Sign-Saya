import 'package:flutter_test/flutter_test.dart';
import 'package:sign_saya/ml/hand_tracker.dart';
import 'package:sign_saya/ml/matching/asl_handshape_classifier.dart';

import '../support/landmark_fixtures.dart' as fixtures;

/// Synthetic Letter A pose: four fingers curled into palm, thumb upright along
/// the side of the index finger.
List<Landmark3D> _letterAPose() {
  final fist = fixtures.closedFist();
  return List<Landmark3D>.generate(21, (i) {
    switch (i) {
      case 1:
        return const Landmark3D(-0.04, 0.03, 0.01);
      case 2:
        return const Landmark3D(-0.055, 0.065, 0.01);
      case 3:
        return const Landmark3D(-0.06, 0.095, 0.01);
      case 4:
        return const Landmark3D(-0.06, 0.125, 0.01);
      default:
        return fist[i];
    }
  });
}

void main() {
  const classifier = AslHandshapeClassifier();

  test('supports both legacy and asl_-prefixed sign IDs', () {
    expect(classifier.supportsSign('sign_a'), isTrue);
    expect(classifier.supportsSign('asl_sign_a'), isTrue);
    expect(classifier.supportsSign('num_5'), isTrue);
    expect(classifier.supportsSign('phrase_hello'), isFalse);
  });

  test('recognizes Letter A fist with upright thumb and rejects open palm', () {
    final aResult = classifier.evaluate('sign_a', _letterAPose());
    expect(aResult, isNotNull);
    expect(aResult!.passed, isTrue);
    expect(aResult.score, greaterThanOrEqualTo(0.8));

    final wrongResult = classifier.evaluate('sign_a', fixtures.openPalm());
    expect(wrongResult, isNotNull);
    expect(wrongResult!.passed, isFalse);
    expect(wrongResult.feedbackHints, isNotEmpty);
  });

  test('recognizes open palm as number 5 and rejects closed fist', () {
    final fiveResult = classifier.evaluate('num_5', fixtures.openPalm());
    expect(fiveResult, isNotNull);
    expect(fiveResult!.passed, isTrue);

    final fistResult = classifier.evaluate('num_5', fixtures.closedFist());
    expect(fistResult, isNotNull);
    expect(fistResult!.passed, isFalse);
  });

  test('recognizes pointIndex as Letter D / Number 1', () {
    final dResult = classifier.evaluate('sign_d', fixtures.pointIndex());
    expect(dResult, isNotNull);
    expect(dResult!.passed, isTrue);

    final oneResult = classifier.evaluate('num_1', fixtures.pointIndex());
    expect(oneResult, isNotNull);
    expect(oneResult!.passed, isTrue);
  });

  test('recognizes letterL fixture as Letter L', () {
    final lResult = classifier.evaluate('sign_l', fixtures.letterL());
    expect(lResult, isNotNull);
    expect(lResult!.passed, isTrue);
  });

  test('predictBest auto-detects A, L, D, and 5 without choosing a target', () {
    final predA = classifier.predictBest(_letterAPose());
    expect(predA?.signId, 'sign_a');

    final predL = classifier.predictBest(fixtures.letterL());
    expect(predL?.signId, 'sign_l');

    final predD = classifier.predictBest(fixtures.pointIndex());
    expect(predD?.signId, 'sign_d');

    final pred5 = classifier.predictBest(fixtures.openPalm());
    expect(pred5?.signId, 'num_5');
  });

  test('predictTopK fuses multi-sample custom references with built-in rules', () {
    final top = classifier.predictTopK(
      fixtures.letterL(),
      customReferences: {
        'custom_sign': [fixtures.closedFist(), fixtures.letterL()],
      },
      k: 3,
      minScore: 0.65,
    );
    expect(top, isNotEmpty);
    expect(top.any((p) => p.signId == 'custom_sign'), isTrue);
    expect(top.any((p) => p.signId == 'sign_l'), isTrue);
  });
}
