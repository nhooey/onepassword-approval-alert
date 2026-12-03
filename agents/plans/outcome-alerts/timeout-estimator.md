---
state: proposed
needs: [prompt-history]
touches: [Sources/OnePasswordDialogWatcherCore/TimeoutEstimator.swift, Tests, README.md]
---

# The prompt timeout is estimated from the recorded durations

## Observed state

1Password ends an unanswered prompt after a fixed time, so timed-out prompts pile up at one duration and nothing lasts longer.
[Its log on Neil's Mac](../../reports/2026-11-20-sounds-outcomes-and-timeout.md#what-1passwords-log-shows) shows 439 of 450 timed-out SSH prompts ended between 59.30 s and 60.00 s, but the watcher does not yet learn this ceiling from its own records.

## Desired state

- `TimeoutEstimator.swift` provides a pure function over the newest 200 records from [prompt history](prompt-history.md) matching the newest record's 1Password version, excluding `ended: stopped`, `interrupted: true`, and `outcome: success` decided by a non-duration signal.
- Records with `unknown`, `failure`, or `timeout` all enter without relying on prior verdicts.
- Algorithm:
  1. Sort durations and, for each duration `d`, count those in `[d - 2.0, d]`.
  2. Mark a window dense when it holds at least 5 durations.
  3. Take the dense window with the largest `d` as the ceiling so quick approvals below it do not win.
  4. Allow at most one stray above the ceiling, or at most 1 in 10 of all durations; otherwise return no estimate.
  5. Return the window median as the estimate, and `max(1.0 s, 3 * MAD + half a poll)` as its tolerance.
- With fewer than 5 durations in any window, the estimator falls back to the assumed 59.6 s with 2.0 s tolerance (measured for 1Password 8.12.46) and reports `signal: assumed`.
- `--timeout SECONDS` pins the estimate and disables learning.
- Re-running after each ended prompt adapts to a longer timeout once 5 prompts end there, and resets on a new 1Password version so a shorter timeout is learned cleanly.
- Tests cover all duration cases (empty, 4 samples, 5 samples, quick pile + ceiling, 1 stray, 3 strays in 8 vs 3 in 33, excluded records, version change, the 439/11 fixture), a shuffle invariance property test, and boundary classification.

## Transition

- Implement `Sources/OnePasswordDialogWatcherCore/TimeoutEstimator.swift` and wire `--timeout SECONDS`.
- Add deterministic table tests, edge-boundary tests, and a shuffle-invariance property test in `Tests`, and document `--timeout` in `README.md`.
