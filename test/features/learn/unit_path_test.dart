import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sign_saya/core/widgets/provenance_badge.dart';
import 'package:sign_saya/data/models/lesson.dart';
import 'package:sign_saya/data/models/provenance.dart';
import 'package:sign_saya/data/models/sign_entry.dart';
import 'package:sign_saya/data/models/sign_language.dart';
import 'package:sign_saya/data/models/sign_pack.dart';
import 'package:sign_saya/data/models/unit.dart';
import 'package:sign_saya/data/packs/pack_repository.dart';
import 'package:sign_saya/providers/progress_controller.dart';
import 'package:sign_saya/screens/learn/learn_categories_screen.dart';
import 'package:sign_saya/screens/learn/unit_detail_screen.dart';

import '../../support/fake_progress_repository.dart';

SignEntry _sign(String id, SignLanguage language, String gloss) {
  return SignEntry(
    id: id,
    language: language,
    gloss: gloss,
    symbol: gloss,
    category: SignCategory.alphabet,
    description: 'Description for $gloss.',
    fingerSteps: const ['Step one.'],
    palmOrientation: 'Facing forward',
    tips: 'Tip.',
    funFact: 'Fun fact.',
    difficulty: 1,
    cameraVerifiable: false,
    provenance: const Provenance(kind: ContentProvenance.authorCaptured),
  );
}

PackRepository _testRepository() {
  final aslSigns = [
    _sign('asl_sign_a', SignLanguage.asl, 'Letter A'),
    _sign('asl_sign_b', SignLanguage.asl, 'Letter B'),
    _sign('asl_sign_c', SignLanguage.asl, 'Letter C'),
  ];
  final fslSigns = [
    _sign('fsl_sign_hello', SignLanguage.fsl, 'Hello'),
    _sign('fsl_sign_thanks', SignLanguage.fsl, 'Thank You'),
  ];

  final aslPack = SignPack(
    id: 'asl',
    language: SignLanguage.asl,
    displayName: 'American Sign Language',
    status: PackStatus.shipped,
    signs: aslSigns,
    units: [
      Unit(
        id: 'asl_unit_1',
        language: SignLanguage.asl,
        title: 'ASL Unit One',
        subtitle: 'First ASL unit',
        order: 1,
        lessons: [
          Lesson(
            id: 'asl_lesson_1',
            language: SignLanguage.asl,
            type: LessonType.learn,
            title: 'ASL Lesson One',
            signIds: const ['asl_sign_a'],
            xpReward: 10,
          ),
          Lesson(
            id: 'asl_lesson_2',
            language: SignLanguage.asl,
            type: LessonType.checkpoint,
            title: 'ASL Lesson Two',
            signIds: const ['asl_sign_b'],
            xpReward: 20,
          ),
        ],
        checkpointLessonId: 'asl_lesson_2',
        themeToken: 'teal',
      ),
      Unit(
        id: 'asl_unit_2',
        language: SignLanguage.asl,
        title: 'ASL Unit Two',
        subtitle: 'Second ASL unit',
        order: 2,
        prerequisiteUnitId: 'asl_unit_1',
        lessons: [
          Lesson(
            id: 'asl_lesson_3',
            language: SignLanguage.asl,
            type: LessonType.learn,
            title: 'ASL Lesson Three',
            signIds: const ['asl_sign_c'],
            xpReward: 10,
          ),
        ],
        themeToken: 'indigo',
      ),
    ],
    quizQuestions: const [],
  );

  final fslPack = SignPack(
    id: 'fsl',
    language: SignLanguage.fsl,
    displayName: 'Filipino Sign Language',
    status: PackStatus.experimental,
    signs: fslSigns,
    units: [
      Unit(
        id: 'fsl_unit_1',
        language: SignLanguage.fsl,
        title: 'FSL Unit One',
        subtitle: 'First FSL unit',
        order: 1,
        lessons: [
          Lesson(
            id: 'fsl_lesson_1',
            language: SignLanguage.fsl,
            type: LessonType.learn,
            title: 'FSL Lesson One',
            signIds: const ['fsl_sign_hello'],
            xpReward: 10,
          ),
        ],
        themeToken: 'teal',
      ),
      Unit(
        id: 'fsl_unit_2',
        language: SignLanguage.fsl,
        title: 'FSL Unit Two',
        subtitle: 'Second FSL unit',
        order: 2,
        prerequisiteUnitId: 'fsl_unit_1',
        lessons: [
          Lesson(
            id: 'fsl_lesson_2',
            language: SignLanguage.fsl,
            type: LessonType.learn,
            title: 'FSL Lesson Two',
            signIds: const ['fsl_sign_thanks'],
            xpReward: 10,
          ),
        ],
        themeToken: 'indigo',
      ),
    ],
    quizQuestions: const [],
  );

  return PackRepository([aslPack, fslPack]);
}

ProgressController _testController() {
  return ProgressController(
    repository: FakeProgressRepository(),
    clock: () => DateTime(2026, 12, 10),
  );
}

Widget _app(ProgressController controller, PackRepository repository) {
  return MaterialApp(
    home: LearnCategoriesScreen(
      progressController: controller,
      packRepository: repository,
    ),
  );
}

Future<void> _drainSnackBar(WidgetTester tester) async {
  // Hide any SnackBar shown by a locked tap and let its exit animation
  // and timer finish so nothing pending leaks into the next test (or
  // covers the runner buttons later in this test).
  await tester.pumpAndSettle();
  tester
      .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
      .hideCurrentSnackBar();
  await tester.pumpAndSettle();
  await tester.pump(const Duration(seconds: 5));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'first unit is In progress, second is Locked, and tapping the locked '
    'unit does not navigate',
    (tester) async {
      final controller = _testController();
      await controller.init();
      await tester.pumpWidget(_app(controller, _testRepository()));
      await tester.pumpAndSettle();

      expect(find.text('ASL Unit One'), findsOneWidget);
      expect(find.text('ASL Unit Two'), findsOneWidget);
      expect(find.text('In progress'), findsOneWidget);
      expect(find.text('Locked'), findsOneWidget);

      await tester.tap(find.text('ASL Unit Two'));
      await tester.pump();

      expect(find.byType(UnitDetailScreen), findsNothing);
      expect(find.byType(SnackBar), findsOneWidget);

      await _drainSnackBar(tester);
    },
  );

  testWidgets(
    'completing the first unit marks it Done, unlocks the second, and '
    'tapping the second navigates to UnitDetailScreen',
    (tester) async {
      final controller = _testController();
      await controller.init();
      await tester.pumpWidget(_app(controller, _testRepository()));
      await tester.pumpAndSettle();

      await controller.markUnitCompleted('asl_unit_1');
      await tester.pumpAndSettle();

      expect(find.text('Done'), findsOneWidget);
      expect(find.text('In progress'), findsOneWidget);
      expect(find.text('Locked'), findsNothing);

      await tester.tap(find.text('ASL Unit Two'));
      await tester.pumpAndSettle();

      expect(find.byType(UnitDetailScreen), findsOneWidget);
    },
  );

  testWidgets(
    'lesson runner locks later lessons, masters on Got it, sends Need '
    'review to Box 1, and checkpoint completion completes the unit',
    (tester) async {
      final controller = _testController();
      await controller.init();
      await tester.pumpWidget(_app(controller, _testRepository()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('ASL Unit One'));
      await tester.pumpAndSettle();
      expect(find.byType(UnitDetailScreen), findsOneWidget);
      expect(find.text('ASL Lesson One'), findsOneWidget);
      expect(find.text('ASL Lesson Two'), findsOneWidget);

      // Second lesson is locked until the first completes: tapping it
      // must not open the runner.
      await tester.tap(find.text('ASL Lesson Two'));
      await tester.pump();
      expect(find.text('Got it'), findsNothing);
      expect(find.byType(SnackBar), findsOneWidget);
      await _drainSnackBar(tester);

      // First lesson runner: Got it masters its only sign and pops back.
      await tester.tap(find.text('ASL Lesson One'));
      await tester.pumpAndSettle();
      expect(find.text('Got it'), findsOneWidget);
      expect(find.text('Need review'), findsOneWidget);

      await tester.tap(find.text('Got it'));
      await tester.pumpAndSettle();
      expect(find.text('Got it'), findsNothing);
      expect(controller.state.masteredSignIds, contains('asl_sign_a'));
      expect(controller.state.completedLessonIds, contains('asl_lesson_1'));

      // Second lesson is now unlocked; Need review puts its sign in
      // Leitner Box 1 and, as the checkpoint, completes the unit.
      await tester.tap(find.text('ASL Lesson Two'));
      await tester.pumpAndSettle();
      expect(find.text('Need review'), findsOneWidget);

      await tester.tap(find.text('Need review'));
      await tester.pumpAndSettle();
      expect(controller.state.srsItems['asl_sign_b']?.box, 1);
      expect(controller.state.completedLessonIds, contains('asl_lesson_2'));
      expect(controller.state.completedUnitIds, contains('asl_unit_1'));
    },
  );

  testWidgets(
    'switching language to FSL renders the experimental banner and FSL units',
    (tester) async {
      final controller = _testController();
      await controller.init();
      await tester.pumpWidget(_app(controller, _testRepository()));
      await tester.pumpAndSettle();

      expect(find.text('FSL Unit One'), findsNothing);

      await tester.tap(find.text('FSL'));
      await tester.pumpAndSettle();

      expect(find.byType(ExperimentalPackBanner), findsOneWidget);
      expect(find.text('FSL Unit One'), findsOneWidget);
      expect(find.text('FSL Unit Two'), findsOneWidget);
      expect(find.text('ASL Unit One'), findsNothing);
      expect(find.text('ASL Unit Two'), findsNothing);
    },
  );
}
