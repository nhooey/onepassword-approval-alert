---
state: proposed
needs: [default-sounds]
touches: [Sources/OnePasswordDialogWatcherCore/Options.swift, Sources/OnePasswordDialogWatcherCore/Alerter.swift, Sources/OnePasswordDialogWatcherCore/ProcessEffects.swift, Tests, README.md]
---

# Six sound flags and a tick volume replace --first-sound and --second-sound

## Observed state

Today a prompt still open after 60 s plays `--second-sound` and sends a second notification.
1Password ends an unanswered prompt at 59.6 s to 60.0 s, [measured from its log](../../reports/2026-11-20-sounds-outcomes-and-timeout.md#what-1passwords-log-shows), so that alert fires as the prompt closes or not at all.

## Desired state

| Flag                          | Plays when                                                       | Default                                 |
| ----------------------------- | ---------------------------------------------------------------- | --------------------------------------- |
| `--prompt-sound FILE`         | a prompt appears                                                 | the [default sounds](default-sounds.md) |
| `--success-sound FILE`        | a prompt ends approved                                           | the same                                |
| `--failure-sound FILE`        | a prompt ends refused or failed, first or third onwards in a row | the same                                |
| `--second-failure-sound FILE` | the second failure in a row                                      | the same                                |
| `--tick-sound FILE`           | each second while a prompt is open                               | the same                                |
| `--tick-volume N`             | sets the tick's volume, 0 to 1                                   | `0.25`                                  |
| `--timeout-sound FILE`        | a prompt ends at the timeout                                     | the same                                |

- Each sound flag takes a file path, rejects an empty or missing value as a usage error naming the flag, and stops startup with exit 2 if the file cannot be read.
- `--first-sound` and `--second-sound` are removed and rejected as unknown arguments.
- `--help` lists all six sound flags with their default paths, `--tick-volume` with its default, and when each plays.
- The 60 s still-open alert and second notification are replaced by the timeout sound.
- `Options` holds `promptSound`, `successSound`, `failureSound`, `secondFailureSound`, `timeoutSound`, `tickSound`, and `tickVolume`, and the alerter counts consecutive failures reset by a success or a timeout.
- `AlertEffect.playSound` carries six cases (`prompt`, `success`, `failure`, `secondFailure`, `timeout`, `tick`), and `AlertCommands` holds the six paths and the tick's volume set on its `NSSound`.
- The tick plays once a second from the prompt sound until the prompt ends, and stops before the outcome sound.
- The notification is sent when a prompt appears and removed when none is left; outcomes send no notification.
- Any sound still playing when the next one starts is stopped first so an outcome is never heard over the prompt sound.
- Option parser tests cover each flag, missing values, and the two removed flags; alerter tests cover each outcome playing its sound once; `--dry-run` prints `alert sound success (prompt approved after 4.5 s)` and plays nothing.

## Transition

- Replace `--first-sound` and `--second-sound` with the six sound flags and `--tick-volume` in `Options.swift`, `Alerter.swift`, and `ProcessEffects.swift`.
- Remove the 60 s still-open alert and second notification, and stop any active sound before playing the next one.
- Update `Tests` and `README.md` to cover the new flags, `--help`, and `--dry-run` output.
