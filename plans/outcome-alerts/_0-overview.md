---
state: proposed
needs:
  - default-sounds
  - alert-configuration
  - prompt-history
  - timeout-estimator
  - outcome-observations
  - outcome-detection
observed-commit: 3c5f69e
---

# Outcome-driven prompt alerts

Upgrade 1Password approval alerts from two fixed timers to outcome-driven sounds with a learned per-version prompt timeout.

## Observed state

This repository contains no Swift source files and holds the baseline research in [Alert sounds, prompt outcomes and the prompt timeout, measured on one Mac](../../docs/research/2026-11-20-sounds-outcomes-and-timeout.md).
In `nhooey/shell-skills`, `commands/onepassword-dialog-watcher/` plays `--first-sound` (`Antic-EncoreInfinitum.caf`) when a prompt appears and `--second-sound` (`Text-Message-Acknowledgement-Exclamation.caf`) after 60 s, persists no history across runs, and tracks no prompt outcomes.

## Desired state

- **Six alert sounds and tick volume:** a prompt plays the prompt sound on appearance, plays the tick sound once per second at `--tick-volume` (default `0.25`) while open, and stops ticking when it ends to play one outcome sound (`success`, `failure`, second consecutive `failure`, or `timeout`) once on non-shutdown closes.
- **Paired contours and failure streak:** the prompt sound (`multiway_join.caf`) rises low-to-high and the success sound (`multiway_leave.caf`) mirrors it high-to-low, while a second consecutive failure plays `--second-failure-sound` before returning to `--failure-sound` on the third failure.
- **CLI sound flags:** `--prompt-sound`, `--success-sound`, `--failure-sound`, `--second-failure-sound`, `--tick-sound`, `--tick-volume`, and `--timeout-sound` configure every sound with shipped macOS system defaults.
- **Learned timeout:** ended prompt durations and outcomes persist across runs in a JSONL state file, and a per-version estimator learns how long 1Password keeps an unanswered prompt open so closes near that ceiling classify as `timeout`.
- **Dry-run trace:** `--dry-run` prints each ended prompt's duration, outcome, deciding signal, and active timeout estimate without playing audio.
- **Explicit uncertainty:** indeterminate early closes record and print `unknown` and play the sound specified in [the outcome-detection node](outcomes/outcome-detection.md).
- **1Password-scoped detection:** window and log monitoring cover `1Password`-owned prompts across any local caller, leaving non-1Password dialogs such as local credential-proxy confirmations out of scope.
- **Independence from repository move:** every change targets paths relative to the Swift package root, whether applied in `nhooey/shell-skills` under `commands/onepassword-dialog-watcher/` or in `nhooey/onepassword-approval-alert` after [the repository migration](../own-repository/_0-overview.md).

### Check

- All child leaves in `sounds/`, `timeout/`, and `outcomes/` are implemented and `nix flake check` passes.

## Scope boundaries

- **Non-Goals:** monitoring non-1Password dialogs or local credential-proxy confirmations.
