# Sign Saya: engineering case study

Sign Saya is a Flutter app for practicing sign language. Its central
engineering problem was not rendering lessons — it was giving feedback a
learner can trust. This case study records the decisions that kept the
feedback honest while the live camera tracker is still pending.

## Context: the feedback-loop problem

Static charts and videos cannot see the learner. A beginner can hold a
handshape that looks close in a mirror and still be wrong, then rehearse the
error. Closing that loop needs a camera, a reference pose, and a comparison
the app can defend.

That last requirement is the hard part. A practice score is a claim: "your
handshape matched the reference this closely." If the number behind that
claim is invented, the app trains false confidence — worse than no feedback
at all. For a sign language taught to hearing beginners, and eventually
impacting Deaf learners and teachers, a fabricated score also destroys the
project's credibility with the community it is meant to serve.

## The turning point: deleting a fake accuracy formula

An early practice flow reported a reassuring number computed as:

```dart
94 + targetSign.id.hashCode.abs() % 6
```

Nothing about that expression observes the learner. It derives a value in
the 94–99 range from the target sign's id hash, so every attempt received a
high, passing-looking score that meant nothing. Shipping it would have
published a fake result as if it were a measurement.

Deleting the formula was the turning point for the project rules:

- **No score without an observation.** If there are no real landmarks and no
  reference pose, the UI shows no score. `CameraTestScreen` instead falls
  back to an honest Self-check mode.
- **Similarity is not accuracy.** The replacement is the pure-Dart
  `PoseMatcher`: it normalizes 21 landmarks, computes a weighted geometric
  distance to a reference pose, and reports form similarity with per-finger
  feedback. That score describes the observed handshape only; it is never
  presented as sign-recognition accuracy.
- **Unbuilt tracking is stated, not simulated.** The app does not run a
  timer-based fake verification flow. Live tracking is pending, and the UI
  says so.

## Key decisions and tradeoffs

| # | Decision | Why | Tradeoff accepted |
| --- | --- | --- | --- |
| 1 | Pure-Dart `domain/` core plus a `HandTracker` seam (`lib/domain/`, `lib/ml/hand_tracker.dart`) | XP, hearts, streaks, unlocking, achievements, and SRS are rules over an immutable `ProgressState`; the tracker is an interface with `UnavailableHandTracker` and a test `FakeHandTracker`. All of it is testable without a hardware camera or a Flutter binding — 92 domain tests run as plain unit tests. | Two hand-tracker implementations exist before any live one does, and older screens still read a legacy `UserProgress` view derived from `ProgressState`. The seam costs indirection now to buy a live tracker later without rewriting screens. |
| 2 | Leitner 5-box SRS over SM-2 (`lib/domain/srs/leitner_scheduler.dart`) | Practice signals here are binary or shallow-pass: correct, shaky, or wrong. SM-2 expects a graded recall quality the app does not honestly have. Leitner's five boxes (10 minutes, 1 day, 2 days, 4 days, 8 days) map directly onto pass / shallow-pass / fail, and a shallow pass resets to box 1 instead of graduating. | Leitner is coarser than SM-2: no per-item ease factor, so scheduling cannot adapt to individual difficulty. For a shallow-pass signal, explainable beats precise-but-invented. |
| 3 | Two-language `SignPack` with `asl_`/`fsl_` scoped ids and explicit `ContentProvenance` (`lib/data/models/`, `lib/data/packs/`) | Ids stay unique across packs, and every sign carries its provenance. ASL entries are `authorCaptured` (43 signs, pending native Deaf signer review). The FSL pack is `experimental`/`prototype`: 7 entries that assert only gloss labels, with placeholder handshape fields and `cameraVerifiable: false`. This honors RA 11106 (the Filipino Sign Language Act) by refusing to fabricate FSL handshapes — no ASL description is copied and relabelled as FSL. | The FSL pack teaches almost nothing yet, and provenance badges add UI and data-model burden. The alternative — plausible-looking unverified FSL content — would be worse: wrong teaching material presented as a national sign language. |
| 4 | Versioned `ProgressRepository` with a pure `migrateV1` migration (`lib/data/repositories/progress_repository.dart`) | Progress is one versioned v2 JSON payload under a single key. Legacy v1 keys are read once, converted by the pure `migrateV1` function (unit-testable without `SharedPreferences`), and persisted as v2. | Migration code must be kept and tested indefinitely, and unparseable stored data needs a safe fallback path. In exchange, users keep their progress across the storage redesign instead of starting over. |

## Honest limitations

- **Live tracking is not wired yet.** The `HandTracker` seam, `PoseMatcher`
  math, and `FakeHandTracker` are built and tested, but a live
  `mediapipe_vision` tracker requires upgrading Flutter 3.29.2 to 3.47+;
  that upgrade is the next milestone. In the current build,
  `CameraTestScreen` defaults to `UnavailableHandTracker` and shows the
  Self-check fallback with no score.
- **Single-hand, static poses only.** Movement, two-handed signs, facial
  grammar, and signing space are out of scope; such ASL entries are marked
  `cameraVerifiable: false`.
- **Content awaits community review.** ASL references are `authorCaptured`
  and pending native Deaf signer review; FSL entries are prototype
  placeholders pending verification against published PFD/KWF sources and
  Deaf-community review. No TESDA certification is claimed, the app is not
  published to any app store, and no content is presented as validated by
  native signers.
- **On-device only.** No backend, accounts, or teacher portal in v1.

## v2 roadmap

1. Upgrade Flutter 3.29.2 to 3.47+ and implement a live `mediapipe_vision`
   `HandTracker` behind the existing seam, so `PoseMatcher` receives real
   landmark frames and real reference poses.
2. Put ASL references through native Deaf signer review and replace the FSL
   prototype placeholders with verified content reviewed by the Deaf
   community.
3. Extend matching beyond static single-hand holds: motion trajectories and
   two-handed signs, with per-sign camera-verifiability decided by verified
   reference data rather than assumed.

## Verification at time of writing

- `flutter analyze`: No issues found.
- `flutter test`: all 185 tests pass, including 92 pure-Dart domain tests.
