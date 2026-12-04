---
state: proposed
needs:
  - default-sounds
touches:
  - Sources/OnePasswordDialogWatcherCore/Options.swift
  - Sources/OnePasswordDialogWatcherCore/Alerter.swift
  - Sources/OnePasswordDialogWatcherCore/ProcessEffects.swift
  - Tests
  - README.md
observed-commit: 3c5f69e
---

# Sound flags and tick volume configuration

## Observed state

In `nhooey/shell-skills`, `onepassword-dialog-watcher` accepts `--first-sound` and `--second-sound`, firing the second sound and a second notification after a prompt remains open for 60 s.
Because 1Password terminates unanswered prompts between 59.6 s and 60.0 s ([measured from its log](../../../agents/reports/2026-11-20-sounds-outcomes-and-timeout.md#what-1passwords-log-shows)), the 60 s alert fires right as the prompt closes or misses it altogether.

## Desired state

### CLI flags

| Flag | Plays or applies when | Default |
| --- | --- | --- |
| `--prompt-sound FILE` | a prompt appears | [Shipped macOS default sounds](default-sounds.md) |
| `--success-sound FILE` | a prompt ends approved | [Shipped macOS default sounds](default-sounds.md) |
| `--failure-sound FILE` | a prompt ends refused or failed (1st or 3rd+ in a row) | [Shipped macOS default sounds](default-sounds.md) |
| `--second-failure-sound FILE` | a prompt fails 2nd in a row | [Shipped macOS default sounds](default-sounds.md) |
| `--tick-sound FILE` | each second while a prompt is open | [Shipped macOS default sounds](default-sounds.md) |
| `--tick-volume N` | sets the tick sound volume from `0` to `1` | `0.25` |
| `--timeout-sound FILE` | a prompt ends at the timeout | [Shipped macOS default sounds](default-sounds.md) |

- **Flag validation:** each sound flag takes a file path; an empty or missing value raises a usage error naming the flag, an unreadable sound file stops startup with exit `2`, and `--tick-volume` validates a finite numeric value in `0...1` (raising a usage error naming the flag otherwise).
- **Removed flags:** `--first-sound` and `--second-sound` are absent and rejected as unknown arguments with the standard usage error, since the tool is unreleased with one user.
- **Help text:** `--help` prints all six sound flags with their default paths, `--tick-volume` with its default `0.25`, and a one-line trigger summary for each.
- **No 60 s open-prompt alert:** the timeout sound and outcome model replace both the 60 s open-prompt sound and the second notification.

### Core behavior and effects

- **`Options`:** exposes `promptSound`, `successSound`, `failureSound`, `secondFailureSound`, `timeoutSound`, `tickSound`, and `tickVolume`.
- **`AlertEffect.playSound`:** carries one of six cases (`prompt`, `success`, `failure`, `secondFailure`, `timeout`, `tick`), with `AlertCommands` storing the six paths and applying `tickVolume` to the tick `NSSound`.
- **Streak and tick lifecycle:** `Alerter` counts consecutive failures (resetting on `success` or `timeout`), schedules the tick once a second from the prompt alert until prompt close, and stops any in-progress sound before starting the next sound so an outcome never overlaps the prompt sound.
- **Notifications:** a notification posts when a prompt appears and clears when no prompt remains open; outcomes send no notification.
- **Dry-run and test coverage:** `--dry-run` prints lines such as `alert sound success (prompt approved after 4.5 s)` without playing audio, option-parser tests cover every flag, missing values, and removed flags, and alerter tests cover each outcome playing its sound once with stubbed effects.

## Transition

1. Update `Options.swift` and `helpText` to replace `--first-sound` and `--second-sound` with the six sound flags plus `--tick-volume`, validating values and sound readability at startup.
2. Expand `AlertEffect.playSound`, `AlertCommands`, and `ProcessEffects.swift` to support the six sound cases, `NSSound` volume assignment for `tick`, and stopping any active sound before playing the next.
3. Update `Alerter.swift` to emit ticks each second while a prompt is open, drop the 60 s open-prompt alert and second notification, and update `--dry-run` output.
4. Update `Tests` and `README.md` to cover all flags, removed-flag rejections, streak logic, and stubbed playback.
