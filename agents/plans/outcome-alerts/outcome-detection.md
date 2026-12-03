---
state: proposed
needs: [timeout-estimator, outcome-observations, alert-configuration]
touches: [Sources/OnePasswordDialogWatcherCore/Outcome.swift, Sources/OnePasswordDialogWatcherCore/Alerter.swift, Sources/OnePasswordDialogWatcherCore/LogSignals.swift, Sources/onepassword-dialog-watcher/main.swift, Tests, README.md]
---

# The program tells success, failure and timeout from what it can observe

## Observed state

The watcher detects when a 1Password prompt appears and disappears, but does not classify whether it ended in success, failure, timeout, or unknown.
Known and guessed signals are catalogued in [the report](../../reports/2026-11-20-sounds-outcomes-and-timeout.md#how-a-prompt-ends), and [outcome observations](outcome-observations.md) will confirm or revise the guessed rules before approval.

## Desired state

The program asks for no permissions: window titles are used only when readable, and `1Password_rCURRENT.log` only when the file can be opened.

| Signal                     | From                                                                 | Tells                                                           | Standing                         |
| -------------------------- | -------------------------------------------------------------------- | --------------------------------------------------------------- | -------------------------------- |
| How long the prompt was up | the window list, twice a second                                      | a timeout, against the estimate                                 | known                            |
| How it closed              | the window went, or the program was stopped                          | whether the duration is whole                                   | known                            |
| A change of size           | the window's bounds between samples                                  | a move from Touch ID to a password field, perhaps               | guessed                          |
| The same prompt again      | a new window of the same size within 3 s                             | a client retrying after a failure, perhaps                      | guessed                          |
| 1Password's log            | `1Password_rCURRENT.log`, read from where it ended at the last sample | a refusal or a timeout of an SSH prompt; nothing for an approval | known for SSH, guessed for `op`  |
| The title                  | the window list, only with Screen Recording permission               | the kind of request, perhaps                                    | guessed                          |

Outcomes are decided once when a prompt's window disappears, in priority order:

1. **Stopped:** the program is stopping; no outcome sound is played and the record says `ended: stopped`.
2. **Timeout:** the duration is within tolerance of the [timeout estimate](timeout-estimator.md), or the log gained `ssh authorization prompt timed out` or `AppCancel invoked by a timed-out prompt`.
3. **Failure, by the log:** the log gained `Session was not authorized`, `received error from SSH auth prompt`, or `prompt error response from CLI rich auth prompt`, and rule 2 did not match (pending Neil's decision on whether a cancel should be silent if the log distinguishes it).
4. **Failure, by what follows (guessed):** a prompt of the same size appears within 3 s; the verdict waits 3 s and the new prompt plays the failure sound in place of the prompt sound once.
5. **Success:** none of the above, and the log was readable.
6. **Unknown:** none of the above, and the log was unreadable; plays the success sound and records `unknown`.

- A failed attempt that leaves the prompt open plays nothing unless observations show a window resize that warrants a once-per-prompt failure sound.
- Multiple simultaneous prompts each track their own window id, record, and verdict; log lines without a window id are attributed to the prompt closing at the next sample (oldest first on ties).
- `Outcome.swift` holds the outcome type and pure verdict function; `LogSignals.swift` parses log lines purely and tails rotated log files quietly, with `--log-file FILE` and `--no-log`; `Alerter` holds each prompt until its verdict, plays the outcome sound, and appends to [prompt history](prompt-history.md).
- Tests cover every rule, rule precedence, missing signals, stubbed-clock alerter cases, log rotation and split reads, and a `--dry-run` replay of the observation sitting.

## Transition

- Implement `Outcome.swift` and `LogSignals.swift`, wire `--log-file` and `--no-log` in `main.swift`, and connect verdict dispatch and history recording in `Alerter.swift`.
- Add unit tests for `Outcome`, `LogSignals`, and `Alerter`, update `README.md`, and verify against a `--dry-run` sitting.
