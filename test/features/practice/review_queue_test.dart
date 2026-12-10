import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sign_saya/data/packs/pack_repository.dart';
import 'package:sign_saya/domain/domain.dart';
import 'package:sign_saya/providers/progress_controller.dart';
import 'package:sign_saya/screens/practice/practice_home_screen.dart';
import 'package:sign_saya/screens/practice/review_queue_screen.dart';

import '../../support/fake_progress_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DateTime now;

  setUp(() {
    now = DateTime(2026, 3, 4, 12);
  });

  Future<ProgressController> buildController({
    Map<String, SrsItem> srsItems = const {},
    bool zeroHearts = false,
  }) async {
    final state = ProgressState(
      today: DateOnly.fromDateTime(now),
      srsItems: srsItems,
      lastHeartLossAt: zeroHearts ? now : null,
      heartsRemainingAtLastLoss: zeroHearts ? 0 : 5,
    );
    final controller = ProgressController(
      repository: FakeProgressRepository(state),
      clock: () => now,
    );
    await controller.init();
    return controller;
  }

  void useLargeSurface(WidgetTester tester) {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
  }

  testWidgets('empty queue renders the All caught up empty state', (
    tester,
  ) async {
    useLargeSurface(tester);
    final controller = await buildController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: ReviewQueueScreen(
          progressController: controller,
          packRepository: PackRepository.instance,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('All caught up! No signs due for review.'),
      findsOneWidget,
    );
  });

  testWidgets('only due items appear and Got it advances the Leitner box', (
    tester,
  ) async {
    useLargeSurface(tester);
    final controller = await buildController(
      srsItems: {
        'asl_sign_a': SrsItem(
          signId: 'asl_sign_a',
          box: 1,
          dueAt: now.subtract(const Duration(hours: 1)),
        ),
        'asl_sign_b': SrsItem(
          signId: 'asl_sign_b',
          box: 1,
          dueAt: now.add(const Duration(days: 1)),
        ),
      },
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: ReviewQueueScreen(
          progressController: controller,
          packRepository: PackRepository.instance,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Due item is shown; the future-scheduled item is not.
    expect(find.text('Letter A'), findsOneWidget);
    expect(find.text('Box 1'), findsOneWidget);
    expect(find.text('Letter B'), findsNothing);
    expect(find.text('Got it'), findsOneWidget);
    expect(find.text('Still learning'), findsOneWidget);
    expect(find.text('Needed hint'), findsOneWidget);

    // Hint reveals description, finger steps, and palm orientation.
    await tester.tap(find.text('Show hint'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Make a fist with your thumb'), findsOneWidget);
    expect(find.textContaining('Form a tight fist'), findsOneWidget);
    expect(find.textContaining('Facing forward / outward'), findsOneWidget);

    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();

    // Pass from box 1 advances to box 2 and leaves the queue.
    expect(controller.state.srsItems['asl_sign_a']!.box, 2);
    expect(find.text('Letter A'), findsNothing);
    expect(find.text('Review complete'), findsOneWidget);
    expect(find.textContaining('All caught up'), findsOneWidget);
  });

  testWidgets(
    'review queue stays tappable on PracticeHomeScreen at zero hearts',
    (tester) async {
      useLargeSurface(tester);
      final controller = await buildController(zeroHearts: true);
      addTearDown(controller.dispose);

      expect(controller.hearts, 0);
      expect(controller.canPractice, isFalse);

      await tester.pumpWidget(
        MaterialApp(
          home: PracticeHomeScreen(
            progressController: controller,
            packRepository: PackRepository.instance,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Hearts: 0/5'), findsOneWidget);
      expect(find.textContaining('Due Reviews: 0'), findsOneWidget);
      expect(find.textContaining('Hearts empty'), findsOneWidget);

      final reviewCard = find.text('Leitner Review Queue');
      expect(reviewCard, findsOneWidget);
      await tester.ensureVisible(reviewCard);
      await tester.pumpAndSettle();

      await tester.tap(reviewCard);
      await tester.pumpAndSettle();

      expect(find.byType(ReviewQueueScreen), findsOneWidget);
    },
  );
}
