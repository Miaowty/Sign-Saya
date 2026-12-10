import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sign_saya/ml/hand_tracker.dart';
import 'package:sign_saya/ml/unavailable_hand_tracker.dart';
import 'package:sign_saya/providers/progress_controller.dart';
import 'package:sign_saya/screens/camera_test/camera_test_screen.dart';

import '../../support/fake_hand_tracker.dart';
import '../../support/landmark_fixtures.dart' as fixtures;

HandFrame _frameWith(List<Landmark3D> pose) {
  return HandFrame(
    timestampMs: 0,
    hands: [
      HandObservation(
        handedness: Handedness.right,
        handednessScore: 1.0,
        worldLandmarks: pose,
        imageLandmarks: const <Landmark2D>[],
      ),
    ],
  );
}

Future<ProgressController> _pumpScreen(
  WidgetTester tester, {
  required HandTracker tracker,
  List<Landmark3D>? referencePose,
}) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = const Size(480, 1200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final controller = ProgressController();
  await tester.pumpWidget(
    MaterialApp(
      home: CameraTestScreen(
        progressController: controller,
        handTracker: tracker,
        referencePose: referencePose,
        enableCameraPreview: false,
      ),
    ),
  );
  await tester.pump();
  return controller;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'live tracking: matching frame shows computed score, Sign Matched, '
    'and awards camera test exactly once across multiple passing frames',
    (tester) async {
      final tracker = FakeHandTracker();
      final controller = await _pumpScreen(
        tester,
        tracker: tracker,
        referencePose: fixtures.openPalm(),
      );

      tracker.addFrame(_frameWith(fixtures.openPalm()));
      await tester.pump();
      await tester.pump();

      expect(find.text('Form similarity: 100%'), findsOneWidget);
      expect(find.textContaining('Sign Matched'), findsOneWidget);
      expect(controller.cameraTestsCount, 1);

      // Additional passing frames must not double-award.
      tracker.addFrame(_frameWith(fixtures.openPalm()));
      await tester.pump();
      tracker.addFrame(_frameWith(fixtures.openPalm()));
      await tester.pump();

      expect(controller.cameraTestsCount, 1);
    },
  );

  testWidgets(
    'live tracking: mismatched frame shows below-threshold score with '
    'feedback hints and does not award',
    (tester) async {
      final tracker = FakeHandTracker();
      final controller = await _pumpScreen(
        tester,
        tracker: tracker,
        referencePose: fixtures.openPalm(),
      );

      tracker.addFrame(_frameWith(fixtures.closedFist()));
      await tester.pump();
      await tester.pump();

      final scoreFinder = find.textContaining('Form similarity:');
      expect(scoreFinder, findsOneWidget);
      final scoreText = tester.widget<Text>(scoreFinder).data!;
      final percent = int.parse(
        RegExp(r'(\d+)%').firstMatch(scoreText)!.group(1)!,
      );
      expect(percent, lessThan(75));

      expect(find.textContaining('Sign Matched'), findsNothing);
      expect(find.textContaining('Adjust your'), findsWidgets);
      expect(controller.cameraTestsCount, 0);
    },
  );

  testWidgets(
    'honest fallback: Self-check mode renders with no fabricated percent '
    'and self-check awards review-tier XP only once',
    (tester) async {
      final controller = await _pumpScreen(
        tester,
        tracker: const UnavailableHandTracker(
          HandTrackingAvailability.runtimeUnavailable,
        ),
      );

      expect(find.textContaining('Self-check mode'), findsOneWidget);
      expect(find.textContaining('%'), findsNothing);
      expect(controller.cameraTestsCount, 0);
      expect(controller.xp, 0);

      await tester.tap(find.text('I practiced this sign'));
      await tester.pump();
      await tester.pump();

      expect(controller.xp, 5);
      expect(controller.cameraTestsCount, 0);
      expect(find.textContaining('%'), findsNothing);

      // Repeated press must not award again.
      await tester.tap(find.text('I practiced this sign'));
      await tester.pump();

      expect(controller.xp, 5);
      expect(controller.cameraTestsCount, 0);
    },
  );
}
