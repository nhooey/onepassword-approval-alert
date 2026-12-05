---
state: proposed
touches:
  - Sources/OnePasswordDialogWatcherCore/PromptHistory.swift
  - Sources/OnePasswordDialogWatcherCore/Alerter.swift
  - Sources/OnePasswordDialogWatcherCore/Options.swift
  - Tests
  - README.md
observed-commit: 3c5f69e
---

# Persistent prompt history state file

## Observed state

In `nhooey/shell-skills`, `onepassword-dialog-watcher` tracks each prompt's window ID and start time only in memory and persists nothing across process exits.

## Desired state

### Storage path and CLI flags

- **Default path:** `${XDG_STATE_HOME:-~/.local/state}/onepassword-approval-alert/prompts.jsonl`, created along with its parent directories using permissions `u=rw` on the file.
- **Overrides:** `--state-file FILE` selects an alternate path, and `--no-state` disables both reading and writing history.

### Record schema

Each ended prompt appends one JSON object per line, matching this shape:

```json
{"v":1,"started":"2026-11-20T09:37:06.5Z","duration":59.5,"ended":"closed","outcome":"timeout","signal":"duration","interrupted":false,"width":420,"height":260,"resized":false,"reappeared_after":null,"app":"8.12.46"}
```

| Field | Meaning |
| --- | --- |
| `v` | schema version (`1`) |
| `started` | UTC timestamp when the prompt window was first sampled |
| `duration` | monotonic seconds from first present sample to first absent sample, rounded to `0.1 s` (0.5 s poll resolution) |
| `ended` | `closed` (window vanished) or `stopped` (process exited while window remained open) |
| `outcome` | `success`, `failure`, `timeout`, or `unknown` per [the outcome-detection rules](../outcomes/outcome-detection.md) |
| `signal` | deciding signal: `duration`, `assumed`, `log`, `reappeared`, `resized`, or `none` |
| `interrupted` | `true` when any two consecutive poll samples during the prompt were more than `2 s` apart (sleep or stall) |
| `width`, `height` | window dimensions in points when first sampled |
| `resized` | whether window dimensions changed while open |
| `reappeared_after` | seconds until the next prompt appeared if under `10 s`, else `null` (populated by rewriting the final line) |
| `app` | 1Password bundle version string so timeout shifts across app updates stay separate |

- **Privacy:** records exclude window titles, requester identities, and secrets.

### Retention and concurrency

- **Startup trim:** when reading at startup, if the file exceeds 500 lines, the newest 500 lines are written to a temporary file in the same directory and atomically renamed into place under an advisory file lock.
- **Resilient parsing:** unparseable lines (such as a crash-truncated trailing line, an unknown `v`, or blank lines) are skipped, counted, and reported once as a count on stderr.
- **Atomic appends:** concurrent runs append complete lines shorter than 512 bytes in a single `write` syscall so records do not interleave.

### Code structure and tests

- **`PromptHistory.swift`:** defines the record type, pure encode/decode/trim functions, and an injectable file-backed store passed to `Alerter` so tests can substitute an in-memory store.
- **Verification:** tests cover encode/decode round-trips across every outcome and `null` field, loading a file with a truncated tail line, unknown `v`, and blank line (reporting 3 skipped), atomic trimming from 600 to 500 lines, flushing open prompts with `ended: stopped` on `SIGTERM`, and keeping the target directory empty under `--no-state`.

## Transition

1. Add `--state-file FILE` and `--no-state` parsing in `Options.swift` and document the state file in `README.md`.
2. Implement `PromptHistory.swift` with pure JSONL codec and 500-line retention functions, plus the advisory-locked atomic trimmer and single-`write` appender.
3. Inject the history store into `Alerter.swift` so prompt completion appends records, subsequent prompt appearances backfill `reappeared_after` under 10 s, and `SIGTERM` flushes open prompts as `ended: stopped`.
4. Add unit tests for round-trip encoding, malformed-line counting, atomic trimming, signal shutdown records, and `--no-state`.
