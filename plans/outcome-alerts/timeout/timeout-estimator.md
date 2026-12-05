---
state: proposed
needs:
  - prompt-history
touches:
  - Sources/OnePasswordDialogWatcherCore/TimeoutEstimator.swift
  - Sources/OnePasswordDialogWatcherCore/Options.swift
  - Tests
  - README.md
observed-commit: 3c5f69e
---

# Empirical prompt timeout estimator

## Observed state

In `nhooey/shell-skills`, `onepassword-dialog-watcher` hardcodes a 60 s open-prompt threshold.
1Password's own log on Neil's Mac shows unanswered prompts clustering at a fixed ceiling (439 of 450 timed-out SSH prompts ended between 59.30 s and 60.00 s in [Alert sounds, prompt outcomes and the prompt timeout, measured on one Mac](../../../agents/reports/2026-11-20-sounds-outcomes-and-timeout.md#what-1passwords-log-shows)).

## Desired state

### Input filtering

The estimator reads the newest 200 records from [the prompt history](prompt-history.md) matching the newest record's `app` version, excluding:

- `ended: stopped` (process exit truncated duration);
- `interrupted: true` (sleep or stall inflated duration);
- `outcome: success` decided by any signal other than `duration` (approvals reflect user speed, not the timeout).

Records with `outcome` values `unknown`, `failure`, and `timeout` all enter without relying on prior timeout labels, keeping estimation independent of previous verdicts.

### Density-ceiling algorithm

A pure function maps filtered durations to an estimate and tolerance (or none):

1. **Windows:** sort filtered durations and for each duration `d` count values in `[d − 2.0, d]` (a 2 s span equal to four 0.5 s polls).
2. **Dense threshold:** classify a window as dense when it holds at least 5 durations (five samples within 2 s against a 0.05 s empirical spread distinguish a real timeout ceiling from isolated slow users).
3. **Ceiling selection:** pick the dense window with the largest `d` so quick approvals never mask the upper timeout pile.
4. **Upper stray guard:** permit at most one duration strictly above the selected window as a stray; if two or more lie above it and exceed 1 in 10 of all filtered durations, conclude no ceiling exists and fall back.
5. **Estimate and tolerance:** take the median of the selected window's durations as the estimate, and `max(1.0, 3 * MAD + 0.25)` (three times the window's median absolute deviation plus half a poll) as the tolerance.

A prompt whose duration falls within `estimate ± tolerance` closed at the timeout.

### Cold start, version changes, and overrides

- **Cold start:** when no dense window has at least 5 durations or no ceiling passes the stray guard, use the assumed 1Password 8.12.46 baseline of `59.6 s` with tolerance `2.0 s`, recording `signal: assumed` instead of `duration`.
- **App version changes:** filtering to the newest record's `app` version lets a shorter timeout after a 1Password update take effect after 5 timeouts without being shadowed by the earlier version's higher pile, whereas a longer timeout within the same version wins as soon as 5 prompts reach it.
- **Manual override:** `--timeout SECONDS` sets a fixed estimate and disables learning, covering timeout setting changes made within a single `app` version before 200 records roll over.

### Verification matrix

| Input durations | Expected result |
| --- | --- |
| None | assumed `59.6`, tolerance `2.0` |
| 4 at `59.5` | assumed |
| 5 at `59.0`, `59.5`, `59.5`, `59.5`, `60.0` | `59.5`, tolerance `1.0` |
| 40 in `1.5...6.0` and 5 in `59.0...60.0` | about `59.5` (quick cluster does not win) |
| 5 near `59.5` and 1 at `180` | about `59.5` (one stray allowed) |
| 5 near `59.5` and 3 in `100...300` | assumed (no ceiling) |
| 30 near `59.5` and 3 in `100...300` | about `59.5` (3 of 33 within 1 in 10) |
| 5 near `59.5` marked `interrupted`, `stopped`, or logged `success` | assumed (all excluded) |
| 5 near `59.5` on version A, then 5 near `30.0` on version B | about `30.0` |
| Synthetic log sample: 439 in `59.30...60.00` and 11 under `40` | `59.6 ± 0.1`, tolerance `1.0` |

- **Invariance and boundary tests:** shuffling inputs produces an identical result, and at `59.5 ± 1.0`, `58.5 s` classifies as timeout while `58.0 s` does not.

## Transition

1. Implement `TimeoutEstimator.swift` with the pure record filter, density-window ceiling estimator, assumed fallback (`59.6 ± 2.0 s`), and `--timeout SECONDS` override support.
2. Add `--timeout SECONDS` CLI handling in `Options.swift` and document it in `README.md`.
3. Add all ten table cases, the input-permutation property test, and boundary classification tests in `Tests`.
