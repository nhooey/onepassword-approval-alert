---
state: proposed
touches: [agents/reports]
---

# What each outcome looks like in the window list is observed, not guessed

## Observed state

[The report](../../reports/2026-11-20-sounds-outcomes-and-timeout.md#known-and-guessed) marks seven statements about failed and timed-out prompts as guessed.
`--dry-run` already prints every change to a 1Password window with a timestamp, but the live observation sitting has not yet been run.

## Desired state

- A dated report `agents/reports/<date>-prompt-outcomes-observed.md` records a table of every case (approve, cancel, failed Touch ID, wrong password, timeout, locked app) for both SSH signatures and `op` reads against window changes and matching 1Password log lines.
- Each of the seven guesses is explicitly marked confirmed or refuted:
  - Whether the window closes on a timeout, and how long after the log line.
  - Whether a failed attempt changes the window (size, layer, or second window).
  - Whether a prompt reappears after a failure or cancel, how soon, and with which window id and size.
  - Which log lines mark a cancel, a failed attempt, and a wrong password, and whether `op` prompts log like SSH prompts.
  - Whether a launchd agent can read the log folder without a privacy prompt.
  - What titles prompts have, if Screen Recording permission is granted for the sitting (the program still never asks for it).
- The [outcome detection](outcome-detection.md) node's rules are updated to match the observed facts before it is approved.

## Transition

- Run `--dry-run` during one sitting with Neil at the keyboard covering all six cases for SSH and `op`, and pair the dry-run output with 1Password's log lines.
- Test reading 1Password's log folder from a throwaway launchd job.
- Write `agents/reports/<date>-prompt-outcomes-observed.md` and update [outcome detection](outcome-detection.md) with the confirmed signals.
