---
state: proposed
touches:
  - agents/reports
observed-commit: 3c5f69e
---

# Empirical prompt outcome observations

## Observed state

In [Alert sounds, prompt outcomes and the prompt timeout, measured on one Mac](../../../agents/reports/2026-11-20-sounds-outcomes-and-timeout.md#known-and-guessed), seven statements about prompt window behavior, retries, log accessibility from `launchd`, and `op` logging stand marked as guessed.
No observed-outcomes report exists under `agents/reports/`.
In `nhooey/shell-skills`, `onepassword-dialog-watcher --dry-run` prints timestamped 1Password window changes.

## Desired state

- **Observed-outcomes report:** `agents/reports/<date>-prompt-outcomes-observed.md` records a table correlating each interactive prompt case against observed window events (`--dry-run`) and 1Password log lines, marking every one of the seven guesses confirmed or refuted.
- **Questions settled across an SSH signature (`op-ssh-agent`), an `op` read (`cli_integration`), and a 1Password SDK desktop-app integration read (`WithDesktopAppIntegration`):**
  - **Timeout close behavior:** whether the window closes on timeout and the delay relative to 1Password's log entry.
  - **In-window failures:** whether a wrong finger or wrong password changes window size, layer, or secondary windows.
  - **Prompt reappearance:** whether a failure or cancel spawns another prompt, after what delay, and with which window ID and dimensions.
  - **Log signatures:** which log lines appear for cancel, failed Touch ID, and wrong password, and whether `op` and SDK desktop-app integration logs match SSH logs.
  - **launchd container access:** whether a throwaway `launchd` user agent reads 1Password's log directory without triggering a macOS privacy prompt.
  - **Optional prompt titles:** what window titles appear if Neil grants temporary Screen Recording permission during the sitting (without adding any permission request to the program).
- **Synchronized detection rules:** [the outcome-detection node](outcome-detection.md) incorporates every finding before moving out of `proposed`.

## Transition

1. Run `onepassword-dialog-watcher --dry-run` with timestamped output captured to a file while Neil performs each test case below across an SSH signature, an `op` read, and a 1Password SDK desktop-app integration (`WithDesktopAppIntegration`) read:

| Case | Action performed |
| --- | --- |
| Approve | Authenticate immediately with Touch ID |
| Cancel | Dismiss with Escape or Cancel |
| Failed Touch ID | Present an unregistered finger three times |
| Wrong password | Switch to password entry and submit an incorrect password |
| Timeout | Leave prompt untouched until it closes |
| Locked app | Lock 1Password first, then trigger a prompt |

2. Copy the matching entries from `1Password_rCURRENT.log` beside each `--dry-run` trace and run a throwaway `launchd` job testing read access to 1Password's group-container log path.
3. Write `agents/reports/<date>-prompt-outcomes-observed.md` confirming or refuting all seven guesses from the baseline report.
4. Update [the outcome-detection node](outcome-detection.md) to reflect confirmed window and log behavior.
