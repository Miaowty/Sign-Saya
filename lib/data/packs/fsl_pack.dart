// Filipino Sign Language (FSL) pack — PROTOTYPE ONLY.
//
// HONESTY RULE: no ASL handshape description is ever copied and relabelled
// as FSL. Every entry below is an unverified placeholder: only the gloss
// label (e.g. "hello") is asserted, and every handshape-related field
// states that verification against published PFD/KWF sources and
// Deaf-community review is still pending. `cameraVerifiable` is false for
// all entries because there is no verified handshape to check a camera
// against. Pure Dart: no Flutter imports.

import '../models/lesson.dart';
import '../models/provenance.dart';
import '../models/quiz_question.dart';
import '../models/sign_entry.dart';
import '../models/sign_language.dart';
import '../models/sign_pack.dart';
import '../models/unit.dart';

const Provenance _fslProvenance = Provenance(
  kind: ContentProvenance.prototype,
  region: 'unspecified',
  note:
      'Prototype placeholder entry pending verification against published PFD/KWF sources and Deaf-community review.',
);

const String _placeholder =
    'Prototype placeholder — handshape pending verification against published PFD/KWF sources.';

const List<SignEntry> _fslSigns = [
  SignEntry(
    id: 'fsl_hello',
    language: SignLanguage.fsl,
    gloss: 'Hello',
    symbol: '?',
    category: SignCategory.greetings,
    description: _placeholder,
    fingerSteps: [_placeholder],
    palmOrientation: _placeholder,
    tips: _placeholder,
    funFact:
        'Prototype placeholder entry pending verification against published PFD/KWF sources and Deaf-community review.',
    difficulty: 1,
    cameraVerifiable: false,
    provenance: _fslProvenance,
  ),
  SignEntry(
    id: 'fsl_thank_you',
    language: SignLanguage.fsl,
    gloss: 'Thank You',
    symbol: '?',
    category: SignCategory.greetings,
    description: _placeholder,
    fingerSteps: [_placeholder],
    palmOrientation: _placeholder,
    tips: _placeholder,
    funFact:
        'Prototype placeholder entry pending verification against published PFD/KWF sources and Deaf-community review.',
    difficulty: 1,
    cameraVerifiable: false,
    provenance: _fslProvenance,
  ),
  SignEntry(
    id: 'fsl_please',
    language: SignLanguage.fsl,
    gloss: 'Please',
    symbol: '?',
    category: SignCategory.greetings,
    description: _placeholder,
    fingerSteps: [_placeholder],
    palmOrientation: _placeholder,
    tips: _placeholder,
    funFact:
        'Prototype placeholder entry pending verification against published PFD/KWF sources and Deaf-community review.',
    difficulty: 1,
    cameraVerifiable: false,
    provenance: _fslProvenance,
  ),
  SignEntry(
    id: 'fsl_sorry',
    language: SignLanguage.fsl,
    gloss: 'Sorry',
    symbol: '?',
    category: SignCategory.greetings,
    description: _placeholder,
    fingerSteps: [_placeholder],
    palmOrientation: _placeholder,
    tips: _placeholder,
    funFact:
        'Prototype placeholder entry pending verification against published PFD/KWF sources and Deaf-community review.',
    difficulty: 1,
    cameraVerifiable: false,
    provenance: _fslProvenance,
  ),
  SignEntry(
    id: 'fsl_yes',
    language: SignLanguage.fsl,
    gloss: 'Yes',
    symbol: '?',
    category: SignCategory.phrases,
    description: _placeholder,
    fingerSteps: [_placeholder],
    palmOrientation: _placeholder,
    tips: _placeholder,
    funFact:
        'Prototype placeholder entry pending verification against published PFD/KWF sources and Deaf-community review.',
    difficulty: 1,
    cameraVerifiable: false,
    provenance: _fslProvenance,
  ),
  SignEntry(
    id: 'fsl_no',
    language: SignLanguage.fsl,
    gloss: 'No',
    symbol: '?',
    category: SignCategory.phrases,
    description: _placeholder,
    fingerSteps: [_placeholder],
    palmOrientation: _placeholder,
    tips: _placeholder,
    funFact:
        'Prototype placeholder entry pending verification against published PFD/KWF sources and Deaf-community review.',
    difficulty: 1,
    cameraVerifiable: false,
    provenance: _fslProvenance,
  ),
  SignEntry(
    id: 'fsl_help',
    language: SignLanguage.fsl,
    gloss: 'Help',
    symbol: '?',
    category: SignCategory.needs,
    description: _placeholder,
    fingerSteps: [_placeholder],
    palmOrientation: _placeholder,
    tips: _placeholder,
    funFact:
        'Prototype placeholder entry pending verification against published PFD/KWF sources and Deaf-community review.',
    difficulty: 1,
    cameraVerifiable: false,
    provenance: _fslProvenance,
  ),
];

const List<Unit> _fslUnits = [
  Unit(
    id: 'fsl_unit_starter',
    language: SignLanguage.fsl,
    title: 'Starter (Prototype)',
    subtitle: 'Placeholder glosses pending verification',
    order: 1,
    lessons: [
      Lesson(
        id: 'fsl_unit_starter_learn',
        language: SignLanguage.fsl,
        type: LessonType.learn,
        title: 'Starter (Prototype) — Learn',
        signIds: [
          'fsl_hello',
          'fsl_thank_you',
          'fsl_please',
          'fsl_sorry',
          'fsl_yes',
          'fsl_no',
          'fsl_help',
        ],
        xpReward: 10,
      ),
      Lesson(
        id: 'fsl_unit_starter_practice',
        language: SignLanguage.fsl,
        type: LessonType.practice,
        title: 'Starter (Prototype) — Practice',
        signIds: [
          'fsl_hello',
          'fsl_thank_you',
          'fsl_please',
          'fsl_sorry',
          'fsl_yes',
          'fsl_no',
          'fsl_help',
        ],
        xpReward: 10,
      ),
      Lesson(
        id: 'fsl_unit_starter_checkpoint',
        language: SignLanguage.fsl,
        type: LessonType.checkpoint,
        title: 'Starter (Prototype) — Checkpoint',
        signIds: [
          'fsl_hello',
          'fsl_thank_you',
          'fsl_please',
          'fsl_sorry',
          'fsl_yes',
          'fsl_no',
          'fsl_help',
        ],
        xpReward: 20,
      ),
    ],
    checkpointLessonId: 'fsl_unit_starter_checkpoint',
    themeToken: 'teal',
  ),
];

const List<PackQuizQuestion> _fslQuizQuestions = [
  PackQuizQuestion(
    id: 'fsl_q1',
    language: SignLanguage.fsl,
    unitId: 'fsl_unit_starter',
    signId: 'fsl_hello',
    prompt:
        'Prototype placeholder question: which gloss label is paired with the unverified placeholder entry fsl_hello?',
    options: ['Hello', 'Goodbye', 'Water', 'Friend'],
    correctIndex: 0,
    explanation:
        'Prototype placeholder — fsl_hello is only a gloss label; no verified FSL handshape is asserted.',
    type: PackQuestionType.descriptionToSign,
    difficulty: 1,
  ),
  PackQuizQuestion(
    id: 'fsl_q2',
    language: SignLanguage.fsl,
    unitId: 'fsl_unit_starter',
    signId: 'fsl_thank_you',
    prompt:
        'Prototype placeholder question: which gloss label describes the unverified placeholder entry fsl_thank_you?',
    options: ['Please', 'Thank You', 'Sorry', 'Yes'],
    correctIndex: 1,
    explanation:
        'Prototype placeholder — fsl_thank_you is only a gloss label; no verified FSL handshape is asserted.',
    type: PackQuestionType.signToDescription,
    difficulty: 1,
  ),
  PackQuizQuestion(
    id: 'fsl_q3',
    language: SignLanguage.fsl,
    unitId: 'fsl_unit_starter',
    signId: 'fsl_help',
    prompt:
        'Prototype placeholder question: what is the verified FSL handshape for the gloss Help?',
    options: [
      'Prototype placeholder — handshape pending verification against published PFD/KWF sources.',
      'Verified from an authoritative source',
      'Verified by Deaf-community review',
      'Not needed for FSL',
    ],
    correctIndex: 0,
    explanation:
        'Prototype placeholder — the FSL handshape for Help is not yet verified against published PFD/KWF sources or Deaf-community review.',
    type: PackQuestionType.handshapeClue,
    difficulty: 1,
  ),
];

/// The experimental FSL prototype pack: placeholder glosses only, with no
/// verified handshape claims. See the honesty note at the top of this file.
const SignPack fslPack = SignPack(
  id: 'fsl',
  language: SignLanguage.fsl,
  displayName: 'Filipino Sign Language',
  status: PackStatus.experimental,
  signs: _fslSigns,
  units: _fslUnits,
  quizQuestions: _fslQuizQuestions,
);
