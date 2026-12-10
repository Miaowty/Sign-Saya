import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sign_saya/data/packs/asl_pack.dart';
import 'package:sign_saya/providers/progress_controller.dart';
import 'package:sign_saya/screens/home/home_screen.dart';

import '../../support/fake_progress_repository.dart';

ProgressController _testController() {
  return ProgressController(
    repository: FakeProgressRepository(),
    clock: () => DateTime(2026, 12, 10),
  );
}

Future<void> _pumpHome(
  WidgetTester tester,
  ProgressController controller,
  void Function(int) onNavigateTab,
) async {
  await controller.init();
  await tester.pumpWidget(
    MaterialApp(
      home: HomeScreen(
        progressController: controller,
        onNavigateTab: onNavigateTab,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'renders Sign Saya, daily XP goal, hearts, and first unlocked ASL unit',
    (tester) async {
      final controller = _testController();
      await _pumpHome(tester, controller, (_) {});

      expect(find.text('Sign Saya'), findsOneWidget);
      expect(find.text('0 / 50 XP'), findsOneWidget);
      expect(find.text('5/5'), findsOneWidget);
      expect(find.text(aslPack.units.first.title), findsOneWidget);
    },
  );

  testWidgets(
    'Continue Learning advances to the second ASL unit after the first completes',
    (tester) async {
      final controller = _testController();
      await _pumpHome(tester, controller, (_) {});

      expect(find.text(aslPack.units.first.title), findsOneWidget);

      await controller.markUnitCompleted(aslPack.units.first.id);
      await tester.pumpAndSettle();

      expect(find.text(aslPack.units.first.title), findsNothing);
      expect(find.text(aslPack.units[1].title), findsOneWidget);
    },
  );

  testWidgets('tapping the Due Reviews pill calls onNavigateTab(2)', (
    tester,
  ) async {
    final controller = _testController();
    final navigatedTabs = <int>[];
    await _pumpHome(tester, controller, navigatedTabs.add);

    await tester.ensureVisible(find.text('0 due'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('0 due'));
    await tester.pumpAndSettle();

    expect(navigatedTabs, [2]);
  });
}
