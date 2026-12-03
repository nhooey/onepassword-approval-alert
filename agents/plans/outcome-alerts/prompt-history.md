---
state: proposed
touches: [Sources/OnePasswordDialogWatcherCore/PromptHistory.swift, Sources/OnePasswordDialogWatcherCore/Alerter.swift, Sources/OnePasswordDialogWatcherCore/Options.swift, Tests, README.md]
---

# Each ended prompt is recorded in a small state file that outlives the run

## Observed state

Ended prompts are not persisted across runs, so the watcher has no history from which to learn 1Password's prompt timeout.

## Desired state

- State lives at `${XDG_STATE_HOME:-~/.local/state}/onepassword-approval-alert/prompts.jsonl`, created with its folder, mode `u=rw`.
- `--state-file FILE` selects another path, and `--no-state` records nothing and estimates from nothing.
- One JSON object per line is appended when a prompt ends:

```json
{"v":1,"started":"2026-11-20T09:37:06.5Z","duration":59.5,"ended":"closed","outcome":"timeout","signal":"duration","interrupted":false,"width":420,"height":260,"resized":false,"reappeared_after":null,"app":"8.12.46"}
```

| Field              | Holds                                                                                                     |
| ------------------ | --------------------------------------------------------------------------------------------------------- |
| `v`                | the format's version, `1`                                                                                 |
| `started`          | when the window was first seen, in UTC                                                                    |
| `duration`         | seconds from the first sample that held the window to the first that didn't, to 0.1 s                     |
| `ended`            | `closed`, the window went; or `stopped`, the program was stopped while it was up                          |
| `outcome`          | `success`, `failure`, `timeout`, or `unknown`, as [outcome detection](outcome-detection.md) decided       |
| `signal`           | what decided it: `duration`, `assumed`, `log`, `reappeared`, `resized`, or `none`                         |
| `interrupted`      | true when two samples in the prompt's life were more than 2 s apart: the Mac slept or the program stalled |
| `width`, `height`  | the window's size in points when first seen                                                               |
| `resized`          | whether its size changed while it was up                                                                  |
| `reappeared_after` | seconds until the next prompt appeared, when under 10 s, else null; written by rewriting the last line    |
| `app`              | 1Password's version, from its bundle, so a changed timeout can be told from a changed version             |

- No title, requester, or secret is recorded in the file.
- Duration is measured on the monotonic clock at half-second poll precision so wall-clock jumps do not skew it.
- At startup, files with more than 500 lines are trimmed to the newest 500 via a temporary file in the same folder and atomic rename under an advisory lock.
- Unreadable lines (such as a truncated last line after a crash) are skipped and counted, with the count printed once on stderr.
- Appends write whole lines under 512 bytes in one `write` so two running copies do not tear each other's lines.
- `PromptHistory.swift` defines the record type, pure encode/decode/trim functions, and an injected file store so tests can use an in-memory store.
- Tests verify encode/decode round-trips, corrupt-line skipping, atomic trimming from 600 to 500 lines, `SIGTERM` writing `ended: stopped`, and `--no-state` leaving the folder empty.

## Transition

- Add `Sources/OnePasswordDialogWatcherCore/PromptHistory.swift` with pure serialization/trimming helpers and file storage.
- Wire `--state-file` and `--no-state` into `Options.swift` and inject the history store into `Alerter.swift`.
- Add unit tests and update `README.md`.
