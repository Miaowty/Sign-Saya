# Sign Saya

Learn sign language with your camera: short, Duolingo-style practice loops
with on-device hand tracking and transparent form-similarity feedback —
feedback about how your handshape compares to a reference pose, stated
honestly for what it is.

## Overview

Static charts and videos can show a sign, but they cannot see the learner.
Without feedback, beginners practice in the dark: a handshape can look
"close enough" in a mirror and still be wrong. Sign Saya closes that loop
with short lessons, flashcards and quizzes, and a camera practice flow that
compares the learner's handshape against a reference pose on-device and
reports it as form similarity — not as a fabricated score, and not as
sign-recognition accuracy.

## Architecture

The app is a single Flutter package with a feature-first screen layout and
plain, testable layers underneath. The structure below reflects the actual
`lib/` tree in this repository.

| Path | Responsibility |
| --- | --- |
| `lib/screens/` | Feature screens, grouped by feature: `home/`, `learn/` (categories and lesson detail), `practice/` (practice home, flashcards, quiz), `dictionary/`, `profile/`, and `camera_test/`; `main_navigation_screen.dart` hosts them. |
| `lib/models/` | Pure-Dart data models with no Flutter dependencies: `SignItem`, `LessonModule`, `QuizQuestion`, and `UserProgress`. |
| `lib/core/` | Shared theme (`core/theme/`) and color constants (`core/constants/`). |
| `lib/providers/` | `ProgressController` (a `ChangeNotifier`) owns XP, streak, level, and mastery state. |
| `lib/services/` | `CameraService` wraps the `camera` package (front camera first); `GestureTesterService` drives the practice verification flow; `StorageService` persists progress with `shared_preferences`. |
| `lib/data/` | Static content: `signs_dataset.dart` (the sign catalog) and `lessons_data.dart` (lesson modules and generated quiz questions). |
| `lib/widgets/` | Reusable UI: sign cards, sign detail sheet, and the XP badge. |

Target architecture: a feature-first layout with a pure-Dart `domain/`
core, an `ml/` `HandTracker` seam for on-device tracking, and
two-language `data/` packs (ASL and FSL). The current tree approximates
that shape with pure-Dart `models/` and the `services/` seam, as noted
below.

Two orientation notes, stated plainly:

- There is currently no separate `domain/` or `ml/` package in `lib/`. The
  pure-Dart models plus the `services/` layer are the seam where domain
  logic and on-device tracking live today; extracting a dedicated tracking
  component (e.g. a `HandTracker` behind the services seam) is future work,
  not present structure.
- `pubspec.yaml` declares the `hand_landmarker` package, but it is not yet
  wired into `lib/`. In the current build, `GestureTesterService` simulates
  the verification sequence with timers while that integration is pending.
  Treat any camera-practice result in this build as a placeholder flow, not
  a live handshape measurement.

Progress is stored locally on the device only. There is no backend, no
account system, and no teacher portal in v1.

## Content & Provenance

| Pack | Status | Source |
| --- | --- | --- |
| ASL starter pack | `authorCaptured` | Author-assembled reference material for the starter catalog (alphabet, numbers, greetings, and everyday phrases in `lib/data/signs_dataset.dart`), pending review by native Deaf signers. |
| Filipino Sign Language (FSL) pack | `experimental` / `prototype` | In development; not yet part of the shipped catalog. |

Sign Saya is created in the context of RA 11106 (the Filipino Sign Language
Act) in the Philippines. No TESDA certification or curriculum endorsement
is claimed, and FSL content remains `experimental`/`prototype` until it has
passed native Deaf signer review. Reference material captured by the author
(`authorCaptured`) is a starting point for practice, not a substitute for
learning from Deaf signers.

## Honest Limitations

Read these before trusting the feedback:

- **Static, single-hand poses only in v1.** Signs are modeled as held
  handshapes. Movement, two-handed signs, facial grammar, and signing space
  are out of scope for this version.
- **Form similarity, not recognition.** Practice feedback describes how
  closely a handshape matches a reference pose. It is not a measure of
  whether a sign would be understood, and it is not sign-recognition
  accuracy.
- **Simulated verification in the current build.** As noted above, the
  camera practice flow currently runs on timers in `GestureTesterService`;
  the on-device hand-tracking integration (`hand_landmarker`) is declared
  but not yet connected. Do not cite practice results from this build as
  measurements.
- **No backend or teacher portal in v1.** Progress lives on the device via
  `shared_preferences`. There are no accounts, cohorts, or instructor
  dashboards.
- **References pending native Deaf signer review.** Author-captured
  (`authorCaptured`) references — and the planned `experimental` FSL
  material — must be reviewed by native Deaf signers before being treated
  as authoritative teaching content.

## Local Setup

Requires Flutter 3.29.2 (the version pinned in CI; Dart 3.7).

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

CI (`.github/workflows/ci.yml`) runs the same three checks —
`flutter pub get`, `flutter analyze`, and `flutter test` — on every push
to `main` and every pull request.

## License

MIT — see [LICENSE](LICENSE). Copyright (c) 2026 Lance Barbosa / Miaowty.
