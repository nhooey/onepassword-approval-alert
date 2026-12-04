---
state: proposed
needs:
  - timeout-estimator
  - outcome-observations
  - alert-configuration
touches:
  - Sources/OnePasswordDialogWatcherCore/Outcome.swift
  - Sources/OnePasswordDialogWatcherCore/Alerter.swift
  - Sources/OnePasswordDialogWatcherCore/LogSignals.swift
  - Sources/OnePasswordDialogWatcherCore/Options.swift
  - Sources/onepassword-dialog-watcher/main.swift
  - Tests
  - README.md
observed-commit: 3c5f69e
---

# Multi-signal prompt outcome classification

## Observed state

In `nhooey/shell-skills`, `onepassword-dialog-watcher` detects prompt open and close via `CGWindowListCopyWindowInfo`, emits no outcome classification, and reads no 1Password log files.
[Alert sounds, prompt outcomes and the prompt timeout, measured on one Mac](../../../agents/reports/2026-11-20-sounds-outcomes-and-timeout.md#how-a-prompt-ends) documents which signals are known vs guessed, pending verification by [the outcome-observations sitting](outcome-observations.md).

## Desired state

### Observable signals

The program requests zero extra macOS permissions, using window titles only when Screen Recording permission happens to be present and reading 1Password's log only when the file can be opened:

| Signal | Source | Indicates | Standing |
| --- | --- | --- | --- |
| Prompt duration | window list sampled twice a second | timeout compared against estimator | known |
| Close reason | window vanished vs process stopped | whether recorded duration is complete | known |
| Window resize | window bounds diff across samples | switch from Touch ID to password field | guessed |
| Prompt reappearance | same-size window appearing within `3 s` | client retry after failure | guessed |
| 1Password log | `1Password_rCURRENT.log` tailed by offset | SSH refusal or timeout; silent on approval | known for SSH, guessed for `op` |
| Window title | window list (only if Screen Recording enabled) | request context | guessed |

### Classification rules

Evaluated once when a prompt window disappears, in priority order:

1. **Stopped:** the process is shutting down; play no sound and record `ended: stopped` (`outcome: unknown`, `signal: none`).
2. **Timeout:** duration falls within tolerance of [the timeout estimate](../timeout/timeout-estimator.md) (`signal: duration` or `assumed`), or arrived log lines include `ssh authorization prompt timed out` or `AppCancel invoked by a timed-out prompt` (`signal: log`).
3. **Failure (by log):** rule 2 did not match and arrived log lines include `Session was not authorized`, `received error from SSH auth prompt`, or `prompt error response from CLI rich auth prompt` (`signal: log`).
4. **Failure (by reappearance, guessed):** a prompt of the same width and height appears within `3 s`; hold the verdict for those `3 s`, play the failure sound once in place of the subsequent prompt's prompt sound so a retry is not announced as a fresh prompt, and record `signal: reappeared`.
5. **Success:** none of rules 1–4 matched and 1Password's log was readable (`signal: log`), since approvals emit no log line.
6. **Unknown:** none of rules 1–4 matched and 1Password's log was unreadable; record `outcome: unknown` (`signal: none`) and play the success sound because most early closures are approvals.

An in-window failed Touch ID or wrong password that leaves the prompt open plays no sound by default; if [outcome observations](outcome-observations.md) confirm a reliable window resize on failed attempts, a seventh rule plays the failure sound once per prompt on that resize (`signal: resized`).

### Open decision for Neil: cancel vs failure

Rule 3 classifies user cancellation as `failure` because `Session was not authorized` covers both refusal and cancel in observed logs.
If [outcome observations](outcome-observations.md) reveal a log distinction between user cancel and failure, decide whether user cancellation stays `failure` or plays no sound.

### Concurrent prompts and architecture

- **Concurrent attribution:** each window ID tracks its own start time, state record, and verdict; because log entries lack window IDs, arrived log lines are assigned to the prompt closing on that poll sample (or the next sample when the log precedes window close), or to the older prompt when two close together.
- **`Outcome.swift`:** defines the outcome model and one pure function mapping `(duration, close reason, resized flag, follow-up prompt, arrived log lines, timeout estimate)` to `(outcome, signal)`.
- **`LogSignals.swift`:** contains a pure line-matching function and a file tailer that tracks byte offset, follows log rotation across `1Password_rCURRENT.log`, emits one stderr warning on open failure, and disables log reading cleanly; CLI flags `--log-file FILE` and `--no-log` override or disable the tailer.
- **`Alerter`:** holds each ended prompt until its verdict resolves, triggers the corresponding outcome sound, updates consecutive-failure state, and appends to [the prompt history](../timeout/prompt-history.md).

### Checks

- Pure `Outcome` tests cover every rule, rule priority when multiple match, and missing-signal fallbacks.
- Stubbed-clock `Alerter` tests cover: `59.5 s` close playing timeout, `4 s` close with silent readable log playing success, `4 s` close with unreadable log recording `unknown` and playing success, `2 s` same-size retry playing failure without a prompt sound, and open prompts at `stop()` playing no sound.
- `LogSignals` tests cover rotation mid-prompt, missing file handling, and lines split across read chunks.
- Repeating the [outcome-observations sitting](outcome-observations.md) with `--dry-run` prints the expected outcome for every scenario Neil triggered.

## Transition

1. Revise classification rules and the open cancel question if needed once [outcome observations](outcome-observations.md) settle the seven guesses.
2. Implement pure classification in `Outcome.swift` and log parsing plus rotation-safe tailing in `LogSignals.swift`, adding `--log-file FILE` and `--no-log` to options parsing and `README.md`.
3. Wire `Outcome`, `LogSignals`, `TimeoutEstimator`, and `PromptHistory` into `Alerter.swift` and `main.swift`, holding verdicts up to 3 s for retry detection and attributing log lines across concurrent windows.
4. Add unit tests for `Outcome`, `LogSignals`, and stubbed-clock `Alerter`, then verify every sitting scenario live in `--dry-run`.
