import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sign_saya/core/widgets/provenance_badge.dart';
import 'package:sign_saya/data/models/provenance.dart';
import 'package:sign_saya/data/models/sign_entry.dart';
import 'package:sign_saya/data/models/sign_language.dart';
import 'package:sign_saya/data/models/sign_pack.dart';
import 'package:sign_saya/data/packs/pack_repository.dart';
import 'package:sign_saya/providers/progress_controller.dart';
import 'package:sign_saya/screens/dictionary/dictionary_screen.dart';

import '../../support/fake_progress_repository.dart';

const Provenance _aslProvenance = Provenance(
  kind: ContentProvenance.authorCaptured,
);

const Provenance _fslProvenance = Provenance(kind: ContentProvenance.prototype);

SignEntry _entry({
  required String id,
  required SignLanguage language,
  required String gloss,
  required String symbol,
  required SignCategory category,
  required String description,
  required bool cameraVerifiable,
  required Provenance provenance,
  String? motion,
  int difficulty = 1,
}) {
  return SignEntry(
    id: id,
    language: language,
    gloss: gloss,
    symbol: symbol,
    category: category,
    description: description,
    fingerSteps: ['Test step one for $gloss.', 'Test step two for $gloss.'],
    palmOrientation: 'Facing forward',
    tips: 'Test tip for $gloss.',
    funFact: 'Test fun fact for $gloss.',
    difficulty: difficulty,
    motion: motion,
    cameraVerifiable: cameraVerifiable,
    provenance: provenance,
  );
}

final PackRepository _testRepository = PackRepository([
  SignPack(
    id: 'asl',
    language: SignLanguage.asl,
    displayName: 'American Sign Language',
    status: PackStatus.shipped,
    signs: [
      _entry(
        id: 'asl_test_alpha',
        language: SignLanguage.asl,
        gloss: 'ASL Alpha',
        symbol: 'A',
        category: SignCategory.alphabet,
        description: 'ASL alpha test description.',
        cameraVerifiable: true,
        provenance: _aslProvenance,
      ),
      _entry(
        id: 'asl_test_beta',
        language: SignLanguage.asl,
        gloss: 'ASL Beta',
        symbol: 'B',
        category: SignCategory.greetings,
        description: 'ASL beta test description.',
        cameraVerifiable: true,
        provenance: _aslProvenance,
      ),
      _entry(
        id: 'asl_test_gamma',
        language: SignLanguage.asl,
        gloss: 'ASL Gamma',
        symbol: 'G',
        category: SignCategory.phrases,
        description: 'ASL gamma test description.',
        cameraVerifiable: false,
        provenance: _aslProvenance,
        motion: 'Move the test hand in a small circle.',
        difficulty: 2,
      ),
    ],
    units: const [],
    quizQuestions: const [],
  ),
  SignPack(
    id: 'fsl',
    language: SignLanguage.fsl,
    displayName: 'Filipino Sign Language',
    status: PackStatus.experimental,
    signs: [
      _entry(
        id: 'fsl_test_hello',
        language: SignLanguage.fsl,
        gloss: 'FSL Prototype Hello',
        symbol: '?',
        category: SignCategory.greetings,
        description: 'FSL prototype hello test description.',
        cameraVerifiable: false,
        provenance: _fslProvenance,
        motion: 'Prototype motion pending verification.',
      ),
      _entry(
        id: 'fsl_test_thanks',
        language: SignLanguage.fsl,
        gloss: 'FSL Prototype Thanks',
        symbol: '?',
        category: SignCategory.greetings,
        description: 'FSL prototype thanks test description.',
        cameraVerifiable: false,
        provenance: _fslProvenance,
      ),
    ],
    units: const [],
    quizQuestions: const [],
  ),
]);

Future<ProgressController> _pumpDictionary(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 1400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final controller = ProgressController(repository: FakeProgressRepository());
  await tester.pumpWidget(
    MaterialApp(
      home: DictionaryScreen(
        progressController: controller,
        packRepository: _testRepository,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return controller;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('defaults to ASL pack and search filters results', (
    WidgetTester tester,
  ) async {
    await _pumpDictionary(tester);

    expect(find.text('ASL'), findsOneWidget);
    expect(find.text('FSL'), findsOneWidget);
    expect(find.text('ASL Alpha'), findsOneWidget);
    expect(find.text('ASL Beta'), findsOneWidget);
    expect(find.text('FSL Prototype Hello'), findsNothing);
    expect(find.byType(ExperimentalPackBanner), findsNothing);

    await tester.enterText(find.byType(TextField), 'Alpha');
    await tester.pumpAndSettle();

    expect(find.text('ASL Alpha'), findsOneWidget);
    expect(find.text('ASL Beta'), findsNothing);
    expect(find.text('ASL Gamma'), findsNothing);
  });

  testWidgets(
    'switching to FSL shows experimental banner and prototype badges',
    (WidgetTester tester) async {
      await _pumpDictionary(tester);

      await tester.tap(find.text('FSL'));
      await tester.pumpAndSettle();

      expect(find.byType(ExperimentalPackBanner), findsOneWidget);
      expect(
        find.text(
          'Experimental pack — prototype content pending Deaf-community review.',
        ),
        findsOneWidget,
      );
      expect(find.text('FSL Prototype Hello'), findsOneWidget);
      expect(find.text('FSL Prototype Thanks'), findsOneWidget);
      expect(find.text('ASL Alpha'), findsNothing);
      expect(find.text('Prototype'), findsWidgets);
      expect(find.text('Motion / manual self-check'), findsWidgets);
    },
  );

  testWidgets('tapping an FSL sign shows the full prototype warning', (
    WidgetTester tester,
  ) async {
    final controller = await _pumpDictionary(tester);

    await tester.tap(find.text('FSL'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('FSL Prototype Hello'));
    await tester.tap(find.text('FSL Prototype Hello'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Prototype content — not verified against a published FSL source.',
      ),
      findsOneWidget,
    );
    expect(find.text('FSL prototype hello test description.'), findsOneWidget);
    expect(find.text('Prototype motion pending verification.'), findsOneWidget);
    expect(find.text('Mark as Learned'), findsOneWidget);

    await tester.ensureVisible(find.text('Mark as Learned'));
    await tester.tap(find.text('Mark as Learned'));
    await tester.pumpAndSettle();

    expect(controller.masteredSigns, contains('fsl_test_hello'));
  });
}
