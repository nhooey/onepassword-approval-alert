---
state: proposed
touches:
  - Sources/OnePasswordDialogWatcherCore/Options.swift
  - Sources/OnePasswordDialogWatcherCore/Alerter.swift
  - Tests
  - README.md
observed-commit: 9c70809
---

# Shipped macOS default sounds

## Observed state

In `nhooey/shell-skills`, `onepassword-dialog-watcher` defaults `--first-sound` to `Antic-EncoreInfinitum.caf` and `--second-sound` to `Text-Message-Acknowledgement-Exclamation.caf`, with no failure, second-failure, or tick defaults.
Measured contours and candidates live in [Alert sounds, prompt outcomes and the prompt timeout, measured on one Mac](../../../agents/reports/2026-11-20-sounds-outcomes-and-timeout.md#sounds).

## Desired state

Every default alert uses a sound shipped on a clean macOS installation under `/System`, so the package embeds zero audio assets.
Using `SS` for `/System/Library/Components/CoreAudio.component/Contents/SharedSupport/SystemSounds` and `SR` for `/System/Library/PrivateFrameworks/ScreenReader.framework/Versions/A/Resources/Sounds`:

| Alert | Default path | Audible length | Measured pitch contour |
| --- | --- | --- | --- |
| Prompt | `SS/facetime/multiway_join.caf` | 0.43 s | 261 Hz C4, then 525 Hz C5 |
| Success | `SS/facetime/multiway_leave.caf` | 0.24 s | 525 Hz C5, then 261 Hz C4 |
| Failure (1st and 3rd+ in a row) | `SS/system/head_gestures_double_shake.caf` | 0.39 s | 261 Hz C4, double shake |
| Failure (2nd in a row) | `SR/XcodeLineError.aiff` | 0.26 s | not measured |
| Timeout | `SS/siri/jbl_cancel.caf` | 0.78 s | 393 Hz G4, 261 Hz C4, long 132 Hz C3 |
| Tick (each second open) | `SR/MouseDown.aiff` at volume `0.25` | 0.02 s | not measured |

- **Prompt and success:** share the same C4/C5 octave pair in opposite pitch directions (rising for prompt, falling for success).
- **Failure and consecutive retries:** the first and third-or-later failures play the AirPods head-shake sound on C4, while the second failure in a row plays VoiceOver's `XcodeLineError.aiff` so a failing retry sounds distinct; any `success` or `timeout` resets the failure streak.
- **Timeout:** plays Siri's slow descending cancel tone down to C3.
- **Tick:** plays `MouseDown.aiff` once per second from the prompt alert until the prompt closes, at volume `0.25` so seconds remain audible beneath the other sounds, stopping before the outcome alert fires.
- **Verification:** unit tests assert all six default paths and default tick volume `0.25`, startup rejects unreadable sound paths with exit `2` naming the path, and alerter tests verify a three-failure sequence (`first`, `second`, `first`) plus streak reset after a `success`.

## Transition

1. Define the six default `/System` sound paths and default tick volume `0.25` in `Options.swift` and document them in `README.md`.
2. Add consecutive-failure streak tracking (reset on `success` or `timeout`) and per-second tick scheduling/cancellation in `Alerter.swift`.
3. Add option-default, unreadable-file exit `2`, and failure-streak unit tests in `Tests`.
