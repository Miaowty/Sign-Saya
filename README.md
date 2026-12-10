# Sign Saya

Sign Saya is a Flutter app for practicing sign language with short,
Duolingo-style lessons, flashcards, quizzes, spaced review, and a camera
practice screen. The learning rules, content packs, and hand-pose matching
math are built and tested in pure Dart. Live camera hand tracking is not yet
wired in: the tracking seam exists, but wiring a live tracker waits on a
Flutter SDK upgrade (see [Honest limitations](#honest-limitations)).

## Honest limitations

Read this section before trusting any practice feedback.

- **Live hand tracking is pending the SDK upgrade.** The `HandTracker` seam,
  the weighted `PoseMatcher` math, and the `FakeHandTracker` test double are
  built and tested. Live `mediapipe_vision` wiring requires upgrading
  Flutter 3.29.2 (current, pinned in CI) to 3.47+ and is the next milestone.
  Until then, `CameraTestScreen` runs with `UnavailableHandTracker` by
  default and falls back to an honest Self-check mode that shows no score.
- **Form similarity, not recognition.** When a real tracker and a reference
  pose are supplied, `PoseMatcher` reports how closely an observed handshape
  matches the reference. That is a similarity score for practice feedback,
  not a measure that a sign would be understood, and not a recognition
  accuracy figure. No accuracy percentage is claimed anywhere in this app.
- **Static, single-hand poses only.** Signs are modeled as held handshapes.
  Movement trajectories, two-handed signs, facial grammar, and signing space
  are out of scope in this version. Entries that need motion or two hands
  are marked `cameraVerifiable: false` in the ASL pack.
- **Content is pending Deaf-community review.** ASL entries are
  `authorCaptured` — authored for this app and pending review by native Deaf
  signers. They are a starting point for practice, not authoritative
  teaching content. No certification or endorsement is claimed: there is no
  TESDA certification, and the app is not published to any app store.
- **FSL content is a prototype.** The Filipino Sign Language pack is
  `experimental` with `prototype` provenance. Its entries assert only gloss
  labels; handshape fields are explicit placeholders pending verification
  against published sources and Deaf-community review. No FSL handshape is
  copied from ASL and relabelled.
- **On-device only.** Progress is stored locally with `shared_preferences`.
  There is no backend, no account system, and no teacher portal in v1.

## Quick run

Requires Flutter 3.29.2 (the version pinned in CI; Dart 3.7).

```bash
flutter pub get
flutter analyze   # expected: No issues found!
flutter test      # expected: all tests pass (185 tests)
flutter run
```

CI (`.github/workflows/ci.yml`) runs `flutter pub get`, `flutter analyze`,
and `flutter test` on every push to `main` and every pull request.

## Architecture

The app is a single Flutter package. Learning rules and pose matching live
in pure Dart so they can be tested without a camera, a Flutter binding, or
platform services; screens and storage sit on top of those layers.

| Path | Responsibility |
| --- | --- |
| `lib/domain/` | Pure-Dart learning core: XP rules (`xp_rules.dart`), hearts (`heart_rules.dart`, max 5, one refill per 30 minutes), date-only streak with freezes (`streak_rules.dart`, `date_only.dart`), unit/lesson unlocking (`unlocking_rules.dart`), achievements (`achievements.dart`), the immutable `ProgressState`, and the 5-box Leitner SRS (`srs/leitner_scheduler.dart`, `srs/srs_item.dart`). |
| `lib/data/` | Content and persistence. `models/` defines `SignPack`, `SignEntry` (language-scoped ids such as `asl_sign_a`), `Unit`, `Lesson`, pack quiz questions, and `ContentProvenance`. `packs/asl_pack.dart` holds the shipped ASL pack; `packs/fsl_pack.dart` holds the experimental FSL prototype pack; `packs/pack_repository.dart` indexes both. `repositories/progress_repository.dart` persists a versioned v2 JSON payload and migrates legacy v1 keys via the pure `migrateV1` function. |
| `lib/ml/` | Hand-tracking seam and matching math: the `HandTracker` interface and landmark types (`hand_tracker.dart`), `UnavailableHandTracker` for when no live tracker exists, wrist-relative scale normalization of 21 landmarks (`matching/landmark_normalizer.dart`), and the weighted geometric `PoseMatcher` with per-finger scores and a static `medianPose` helper (`matching/pose_matcher.dart`). |
| `lib/screens/` | Feature screens hosted by `main_navigation_screen.dart`: `home/` (dashboard entry), `learn/` (Unit Path Map in `learn_categories_screen.dart`, lesson runner in `unit_detail_screen.dart`, plus the earlier module-based `lesson_detail_screen.dart`), `practice/` (practice home, flashcards, quiz, and the Leitner Review Queue in `review_queue_screen.dart`, which is never gated by hearts), `dictionary/` (ASL/FSL Dictionary with provenance badges), `profile/` (Profile/Progress dashboard), and `camera_test/` (`CameraTestScreen` with the Self-check fallback described above). |
| `lib/providers/` | `ProgressController` (a `ChangeNotifier`) holds `ProgressState` and delegates every XP, heart, streak, unlocking, achievement, and SRS decision to `lib/domain/`. |
| `lib/services/` | `CameraService` wraps the `camera` package (front camera first) with permission handling. It is currently the only file under `lib/services/`. |
| `lib/models/`, `lib/data/signs_dataset.dart`, `lib/data/lessons_data.dart` | Earlier pure-Dart models and static datasets (`SignItem`, `LessonModule`, `UserProgress`, generated quiz questions). Still used by the home, flashcards, quiz, lesson-detail, and camera screens alongside the newer packs. |
| `lib/core/`, `lib/widgets/` | Shared theme and color tokens, the provenance badge, sign cards, sign detail sheet, and XP badge. |

Notes on the current state:

- `ProgressController` derives the legacy `UserProgress` view from
  `ProgressState`, so older screens keep working while the domain layer owns
  the rules.
- `pubspec.yaml` declares `hand_landmarker`, but no file under `lib/`
  imports it. The planned live-tracking path is `mediapipe_vision` after the
  Flutter 3.47+ upgrade; nothing in `lib/` imports that package today.
- The Leitner scheduler uses five boxes (10 minutes, 1 day, 2 days, 4 days,
  8 days; passing box 5 graduates an item). A shallow pass — correct but
  shaky — is treated as a fail and resets the item to box 1.

## Content and provenance

| Pack | Status | Contents |
| --- | --- | --- |
| American Sign Language (`lib/data/packs/asl_pack.dart`) | `shipped` pack; every entry `authorCaptured` | 43 signs (alphabet, numbers, greetings, everyday phrases), 7 sequential units, 8 quiz questions. Handshape descriptions are authored for Sign Saya and pending review by native Deaf signers. |
| Filipino Sign Language (`lib/data/packs/fsl_pack.dart`) | `experimental` pack; every entry `prototype` | 7 placeholder entries. Only gloss labels are asserted; `cameraVerifiable` is false throughout because there is no verified handshape to check against. |

Sign Saya is created in the context of RA 11106 (the Filipino Sign Language
Act) in the Philippines. That context is a reason to be careful, not a claim
of approval: FSL material stays experimental until it has been verified
against published sources and reviewed by the Deaf community.

## Testing

- `flutter analyze` — expected: `No issues found!`
- `flutter test` — expected: all 185 tests pass.
- `test/domain/` holds 92 pure-Dart unit tests covering XP, hearts, streaks,
  unlocking, achievements, `DateOnly`, and the Leitner scheduler.
- `test/ml/` covers `LandmarkNormalizer` and `PoseMatcher`; `test/data/`
  covers pack integrity, provenance, and the v1-to-v2 progress migration;
  `test/features/` covers the unit path, review queue, camera practice,
  dictionary, and progress dashboard widgets. `test/support/` provides
  `FakeHandTracker`, `FakeProgressRepository`, and landmark fixtures.

## Next milestone

Upgrade Flutter 3.29.2 to 3.47+, wire a live `mediapipe_vision`
`HandTracker` behind the existing seam, and put the ASL references and FSL
prototype through native Deaf signer review before treating any content as
authoritative. See [docs/case-study.md](docs/case-study.md) for the
engineering reasoning behind the current design.

## License

MIT — see [LICENSE](LICENSE). Copyright (c) 2026 Lance Barbosa / Miaowty.
