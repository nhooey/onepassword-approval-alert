---
state: proposed
needs: [default-sounds, alert-configuration, prompt-history, timeout-estimator, outcome-observations, outcome-detection]
---

# Each 1Password prompt sounds when it appears and again when it ends, by outcome

## Desired state

- **Outcome alerts:** a prompt plays the prompt sound when it appears, ticks while open, and plays one of the success, failure, or timeout sounds once when it ends.
- **A pair by ear:** the prompt sound is two beats, low then high, and the success sound is its inverse, high then low, so an approval is heard as the prompt answered.
- **Configurable flags:** every sound has a system default and a CLI flag to replace it.
- **Learned timeout:** the program persists each prompt's duration and outcome across runs and estimates how long 1Password leaves a prompt up, classifying prompts closing near that estimate as timeouts.
- **Transparent dry run:** `--dry-run` prints each ended prompt's duration, outcome, deciding signal, and active timeout estimate.
- **Honest unknowns:** an outcome the program cannot determine is reported as `unknown` in dry-run output and the state file, and plays the sound named in [outcome detection](outcome-detection.md).
- Supporting research lives in [the report](../../reports/2026-11-20-sounds-outcomes-and-timeout.md).
- This plan does not wait for the [move to this repository](../own-repository/own-repository.md); if built before the move, the same changes land in `commands/onepassword-dialog-watcher/` in `nhooey/shell-skills`.
