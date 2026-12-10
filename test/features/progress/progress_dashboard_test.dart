import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sign_saya/data/models/sign_language.dart';
import 'package:sign_saya/data/packs/pack_repository.dart';
import 'package:sign_saya/providers/progress_controller.dart';
import 'package:sign_saya/screens/profile/profile_screen.dart';

import '../../support/fake_progress_repository.dart';

Future<ProgressController> _pumpProfile(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final controller = ProgressController(
    repository: FakeProgressRepository(),
    clock: () => DateTime(2026, 1, 1, 12),
  );
  await controller.init();

  await tester.pumpWidget(
    MaterialApp(home: ProfileScreen(progressController: controller)),
  );
  await tester.pumpAndSettle();
  return controller;
}

Finder _achievementIcon(String name, IconData icon) {
  return find.descendant(
    of: find.ancestor(of: find.text(name), matching: find.byType(Row)),
    matching: find.byIcon(icon),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'fresh state shows full hearts, daily goal, streak, units, locked achievements',
    (tester) async {
      await _pumpProfile(tester);

      expect(find.text('5/5'), findsOneWidget);
      expect(find.text('0 / 50 XP'), findsOneWidget);
      expect(find.text('0d'), findsOneWidget);
      expect(find.text('0/7 units completed'), findsOneWidget);

      for (final name in [
        'First Sign',
        'Ten Signs',
        'Seven-Day Streak',
        'First Unit',
        'Camera Vision Hero',
        'Level 5',
      ]) {
        expect(find.text(name), findsOneWidget, reason: name);
      }

      expect(
        _achievementIcon('First Sign', Icons.lock_outline_rounded),
        findsOneWidget,
      );
      expect(
        _achievementIcon('First Unit', Icons.lock_outline_rounded),
        findsOneWidget,
      );
      expect(
        _achievementIcon('First Sign', Icons.check_circle_rounded),
        findsNothing,
      );
      expect(
        _achievementIcon('First Unit', Icons.check_circle_rounded),
        findsNothing,
      );
    },
  );

  testWidgets(
    'after progress shows reactive hearts, daily XP, achievements, unit completion',
    (tester) async {
      final controller = await _pumpProfile(tester);
      final firstUnitId =
          PackRepository.instance.unitsForLanguage(SignLanguage.asl).first.id;

      await controller.addXp(10);
      await controller.loseOneHeart();
      await controller.markSignMastered('asl_sign_a');
      await controller.markUnitCompleted(firstUnitId);
      await tester.pumpAndSettle();

      expect(controller.hearts, 4);
      expect(controller.xpToday, 70);

      expect(find.text('4/5'), findsOneWidget);
      expect(find.text('70 / 50 XP'), findsOneWidget);
      expect(find.text('${controller.xpToday} / 50 XP'), findsOneWidget);
      expect(find.text('1/7 units completed'), findsOneWidget);

      expect(
        _achievementIcon('First Sign', Icons.check_circle_rounded),
        findsOneWidget,
      );
      expect(
        _achievementIcon('First Unit', Icons.check_circle_rounded),
        findsOneWidget,
      );
      expect(
        _achievementIcon('Ten Signs', Icons.lock_outline_rounded),
        findsOneWidget,
      );
    },
  );
}
